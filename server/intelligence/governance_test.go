package intelligence

import (
	"testing"
	"time"
)

func TestAdmissionHysteresis(t *testing.T) {
	a := NewAdmission(8, 10, 2)
	a.Observe(Pressure{PendingRaft: 10})
	if a.target != 4 {
		t.Fatal(a.target)
	}
	a.Observe(Pressure{PendingRaft: 1, CommitLatency: time.Millisecond})
	if a.target != 5 {
		t.Fatal(a.target)
	}
}

func TestAdmissionFairnessAndRelease(t *testing.T) {
	a := NewAdmission(4, 10, 2)
	if !a.Admit(true).Allowed || !a.Admit(true).Allowed {
		t.Fatal("writes should receive their reserved share")
	}
	if a.Admit(true).Allowed {
		t.Fatal("write share must be bounded")
	}
	if !a.Admit(false).Allowed {
		t.Fatal("reads must remain admissible while writes are active")
	}
	a.Release(true)
	if !a.Admit(true).Allowed {
		t.Fatal("released write slot was not returned")
	}
}
func TestTraceUnknownAndWAL(t *testing.T) {
	tr := NewTracer(8)
	now := time.Now()
	tr.Add(Event{"r", 1, Queued, now})
	tr.Add(Event{"r", 1, WAL, now.Add(2 * time.Second)})
	if tr.Trace("r", 1).Bottleneck != "wal" {
		t.Fatal(tr.Trace("r", 1))
	}
}
func TestPolicies(t *testing.T) {
	if PlanCompaction(100, 90, 100, .9, 10).Batch != 100 {
		t.Fatal("batch")
	}
	w := FairWatchOrder([]Watch{{"b", 2, 1}, {"a", 1, 1}})
	if w[0].ID != "a" {
		t.Fatal(w)
	}
	if LeaseBudget(1000, 2000) != 25 {
		t.Fatal("lease")
	}
	_, e := PlanMaintenance([]Member{{1, false, true, true, 0}, {2, false, false, false, 0}, {3, true, true, false, 0}})
	if e != ErrUnsafeMaintenance {
		t.Fatal(e)
	}
}
