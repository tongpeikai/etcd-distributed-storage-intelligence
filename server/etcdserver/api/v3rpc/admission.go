// Copyright 2026 The etcd Authors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
package v3rpc

import (
	"context"
	"os"
	"sync/atomic"

	"google.golang.org/grpc"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/status"

	pb "go.etcd.io/etcd/api/v3/etcdserverpb"
	"go.etcd.io/etcd/server/v3/etcdserver"
	"go.etcd.io/etcd/server/v3/intelligence"
)

// adaptiveAdmission is opt-in so existing deployments retain their exact
// compatibility behavior. It is deliberately placed in the gRPC path: unlike
// a standalone queue, it bounds work before a request reaches a KV service.
type adaptiveAdmission struct {
	gate   *intelligence.Admission
	active atomic.Int64
}

func newAdaptiveAdmission() *adaptiveAdmission {
	return &adaptiveAdmission{gate: intelligence.NewAdmission(256, 10000, 2000)}
}

func (a *adaptiveAdmission) enabled() bool {
	return os.Getenv("ETCD_EXPERIMENTAL_ADAPTIVE_ADMISSION") == "1"
}

func (a *adaptiveAdmission) intercept(ctx context.Context, req any, _ *grpc.UnaryServerInfo, handler grpc.UnaryHandler) (any, error) {
	if !a.enabled() || !isAdmissionRequest(req) {
		return handler(ctx, req)
	}
	// This is sampled immediately before admission. The counter is maintained
	// by the real proposal wait path, so it includes Raft requests already
	// accepted by this member rather than merely counting gRPC goroutines.
	pending := etcdserver.PendingProposals()
	a.gate.Observe(intelligence.Pressure{
		PendingRaft:  int(pending),
		ApplyBacklog: int(etcdserver.PendingApply()),
	})
	write := isAdmissionWrite(req)
	if d := a.gate.Admit(write); !d.Allowed {
		return nil, status.Error(codes.ResourceExhausted, "etcd adaptive admission budget exhausted")
	}
	a.active.Add(1)
	defer func() { a.active.Add(-1); a.gate.Release(write) }()
	return handler(ctx, req)
}

func isAdmissionRequest(req any) bool {
	switch req.(type) {
	case *pb.RangeRequest, *pb.PutRequest, *pb.DeleteRangeRequest, *pb.TxnRequest:
		return true
	default:
		return false
	}
}

func isAdmissionWrite(req any) bool {
	switch req.(type) {
	case *pb.PutRequest, *pb.DeleteRangeRequest, *pb.TxnRequest:
		return true
	default:
		return false
	}
}
