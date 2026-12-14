package v3compactor

import "testing"

type pressureCompactable struct {
	fakeCompactable
	pressure float64
}

func (p pressureCompactable) CompactionPressure() float64 { return p.pressure }

func TestLoadProviderIsOptional(t *testing.T) {
	var c Compactable = &fakeCompactable{}
	if _, ok := c.(LoadProvider); ok {
		t.Fatal("fake compactable unexpectedly reports load")
	}
	p := pressureCompactable{pressure: .9}
	if p.CompactionPressure() != .9 {
		t.Fatal("pressure was not preserved")
	}
}
