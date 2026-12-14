// Package intelligence contains deterministic, embeddable control-plane
// primitives for etcd reliability experiments. It deliberately does not make
// consistency decisions: callers provide Raft and MVCC observations.
package intelligence

import (
	"errors"
	"sort"
	"sync"
	"time"
)

type Pressure struct {
	PendingRaft, ApplyBacklog int
	CommitLatency             time.Duration
}
type Decision struct {
	Allowed bool
	Reason  string
	Budget  int
}

// Admission implements bounded, hysteretic read/write admission.
type Admission struct {
	mu                  sync.Mutex
	read, write, target int
	high, low           int
	readInFlight        int
	writeInFlight       int
}

func NewAdmission(initial, high, low int) *Admission {
	if initial < 1 {
		initial = 1
	}
	return &Admission{read: initial, write: initial, target: initial, high: high, low: low}
}
func (a *Admission) Observe(p Pressure) {
	a.mu.Lock()
	defer a.mu.Unlock()
	overloaded := p.PendingRaft >= a.high || p.ApplyBacklog >= a.high || p.CommitLatency >= 2*time.Second
	recovered := p.PendingRaft <= a.low && p.ApplyBacklog <= a.low && p.CommitLatency <= 500*time.Millisecond
	if overloaded {
		a.target = max(1, a.target/2)
	} else if recovered {
		a.target++
	}
	a.read, a.write = a.target, a.target
}
func (a *Admission) Admit(write bool) Decision {
	a.mu.Lock()
	defer a.mu.Unlock()
	readLimit := (a.target + 1) / 2
	writeLimit := a.target / 2
	if writeLimit < 1 {
		writeLimit = 1
	}
	if write && (a.writeInFlight >= writeLimit || a.readInFlight+a.writeInFlight >= a.target) {
		return Decision{Reason: "write fairness budget exhausted", Budget: writeLimit - a.writeInFlight}
	}
	if !write && (a.readInFlight >= readLimit || a.readInFlight+a.writeInFlight >= a.target) {
		return Decision{Reason: "read fairness budget exhausted", Budget: readLimit - a.readInFlight}
	}
	if a.target < 1 {
		return Decision{Reason: "budget exhausted"}
	}
	if write {
		a.writeInFlight++
		return Decision{true, "write fairness budget", writeLimit - a.writeInFlight}
	}
	a.readInFlight++
	return Decision{true, "read fairness budget", readLimit - a.readInFlight}
}
func (a *Admission) Release(write bool) {
	a.mu.Lock()
	if write && a.writeInFlight > 0 {
		a.writeInFlight--
	}
	if !write && a.readInFlight > 0 {
		a.readInFlight--
	}
	a.mu.Unlock()
}
func (a *Admission) Reset() {}

type Stage string

const (
	Queued    Stage = "queued"
	Proposed  Stage = "proposed"
	WAL       Stage = "wal"
	Committed Stage = "committed"
	Applied   Stage = "applied"
)

type Event struct {
	RequestID string
	Index     uint64
	Stage     Stage
	At        time.Time
}
type Trace struct {
	RequestID  string
	Index      uint64
	Events     []Event
	Evidence   bool
	Bottleneck string
}
type Tracer struct {
	mu      sync.Mutex
	cap     int
	events  []Event
	dropped uint64
}

func NewTracer(capacity int) *Tracer {
	if capacity < 1 {
		capacity = 1
	}
	return &Tracer{cap: capacity}
}
func (t *Tracer) Add(e Event) {
	t.mu.Lock()
	defer t.mu.Unlock()
	if len(t.events) == t.cap {
		t.events = t.events[1:]
		t.dropped++
	}
	t.events = append(t.events, e)
}
func (t *Tracer) Dropped() uint64 { t.mu.Lock(); defer t.mu.Unlock(); return t.dropped }
func (t *Tracer) Trace(id string, index uint64) Trace {
	t.mu.Lock()
	defer t.mu.Unlock()
	var es []Event
	for _, e := range t.events {
		if e.RequestID == id && (index == 0 || e.Index == index) {
			es = append(es, e)
		}
	}
	sort.Slice(es, func(i, j int) bool { return es[i].At.Before(es[j].At) })
	out := Trace{RequestID: id, Index: index, Events: es, Evidence: len(es) > 0}
	if len(es) < 2 {
		out.Bottleneck = "unknown: insufficient evidence"
		return out
	}
	for i := 1; i < len(es); i++ {
		if es[i].Stage == WAL && es[i].At.Sub(es[i-1].At) > time.Second {
			out.Bottleneck = "wal"
		}
		if es[i].Stage == Applied && es[i].At.Sub(es[i-1].At) > time.Second {
			out.Bottleneck = "apply"
		}
	}
	return out
}

type CompactionPlan struct {
	Revision int64
	Batch    int
	Reason   string
}

func PlanCompaction(latest, history, quota int64, pressure float64, retain int64) CompactionPlan {
	if retain < 1 {
		retain = 1
	}
	if latest <= retain {
		return CompactionPlan{Reason: "retention boundary"}
	}
	batch := 1000
	if pressure > .8 {
		batch = 100
	}
	if quota > 0 && history > quota*8/10 {
		return CompactionPlan{latest - retain, batch, "quota pressure"}
	}
	if history > retain*4 {
		return CompactionPlan{latest - retain, batch, "history growth"}
	}
	return CompactionPlan{Reason: "below trigger"}
}

type Watch struct {
	ID     string
	Lag    int64
	Budget int
}

func FairWatchOrder(w []Watch) []Watch {
	out := append([]Watch(nil), w...)
	sort.SliceStable(out, func(i, j int) bool {
		if out[i].Lag == out[j].Lag {
			return out[i].ID < out[j].ID
		}
		return out[i].Lag < out[j].Lag
	})
	return out
}
func LeaseBudget(expired, raftBacklog int) int {
	if expired < 1 {
		return 0
	}
	b := expired
	if b > 100 {
		b = 100
	}
	if raftBacklog > 1000 {
		b /= 4
	}
	if b < 1 {
		return 1
	}
	return b
}

type Member struct {
	ID                       uint64
	Learner, Healthy, Leader bool
	Applied                  uint64
}

var ErrUnsafeMaintenance = errors.New("maintenance would risk quorum")

func PlanMaintenance(ms []Member) ([]uint64, error) {
	voters := 0
	healthy := 0
	for _, m := range ms {
		if !m.Learner {
			voters++
			if m.Healthy {
				healthy++
			}
		}
	}
	if healthy*2 <= voters {
		return nil, ErrUnsafeMaintenance
	}
	var ids []uint64
	for _, m := range ms {
		if m.Healthy && !m.Leader {
			ids = append(ids, m.ID)
		}
	}
	return ids, nil
}

type Experiment struct {
	Seed     int64
	Scenario string
	Baseline bool
	Records  []string
}

func (e *Experiment) Record(s string) { e.Records = append(e.Records, s) }
func max(a, b int) int {
	if a > b {
		return a
	}
	return b
}
