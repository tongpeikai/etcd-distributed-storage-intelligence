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

func TestTraceRecordsSamplingLossAndApplyBottleneck(t *testing.T) {
	tr := NewTracer(2)
	now := time.Now()
	tr.Add(Event{"other", 9, Queued, now})
	tr.Add(Event{"r", 2, Proposed, now.Add(time.Millisecond)})
	tr.Add(Event{"r", 2, Applied, now.Add(2*time.Second)})
	if tr.Dropped() != 1 {
		t.Fatalf("dropped=%d, want 1", tr.Dropped())
	}
	if got := tr.Trace("r", 2); got.Bottleneck != "apply" || !got.Evidence {
		t.Fatalf("trace=%+v", got)
	}
}

func TestCompactionRetentionAndQuotaBoundaries(t *testing.T) {
	if got := PlanCompaction(10, 100, 1000, 0, 10); got.Reason != "retention boundary" {
		t.Fatalf("got=%+v", got)
	}
	if got := PlanCompaction(100, 900, 1000, 0, 10); got.Reason != "quota pressure" || got.Revision != 90 {
		t.Fatalf("got=%+v", got)
	}
	if got := PlanCompaction(100, 50, 1000, 0, 10); got.Reason != "history growth" {
		t.Fatalf("got=%+v", got)
	}
}

func TestWatchLeaseAndMaintenanceSafety(t *testing.T) {
	ordered := FairWatchOrder([]Watch{{ID: "z", Lag: 4}, {ID: "a", Lag: 4}, {ID: "b", Lag: 1}})
	if ordered[0].ID != "b" || ordered[1].ID != "a" {
		t.Fatalf("order=%+v", ordered)
	}
	if LeaseBudget(0, 0) != 0 || LeaseBudget(1000, 2000) != 25 {
		t.Fatal("lease budget bounds changed")
	}
	ids, err := PlanMaintenance([]Member{{ID: 1, Healthy: true, Leader: true}, {ID: 2, Healthy: true}, {ID: 3, Healthy: true}})
	if err != nil || len(ids) != 2 || ids[0] != 2 || ids[1] != 3 {
		t.Fatalf("ids=%v err=%v", ids, err)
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

func BenchmarkAdmissionPolicy(b *testing.B) {
	a := NewAdmission(64, 128, 8)
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		write := i&1 == 0
		if a.Admit(write).Allowed {
			a.Release(write)
		}
		a.Observe(Pressure{PendingRaft: i % 32, CommitLatency: time.Duration(i%7) * time.Millisecond})
	}
}

func BenchmarkCompactionPlanner(b *testing.B) {
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		_ = PlanCompaction(int64(100+i%100), int64(50+i%900), int64(1000+i%100), float64(i%100)/100, 10)
	}
}

func BenchmarkLeaseBudget(b *testing.B) {
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		_ = LeaseBudget(i%10000, 1+(i%20000))
	}
}
