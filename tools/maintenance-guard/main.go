// Command maintenance-guard performs a quorum-aware, resumable maintenance
// step against an etcd cluster. It intentionally keeps the operation set small:
// status, optional snapshot, and one-member defragmentation.
package main

import (
	"context"
	"encoding/json"
	"flag"
	"fmt"
	"io"
	"os"
	"strings"
	"time"

	clientv3 "go.etcd.io/etcd/client/v3"
)

type record struct {
	Step   string `json:"step"`
	Target string `json:"target,omitempty"`
	Safe   bool   `json:"safe"`
	Detail string `json:"detail"`
}
type state struct {
	Completed map[string]record `json:"completed"`
}

func main() {
	endpoints := flag.String("endpoints", "127.0.0.1:2379", "comma-separated client endpoints")
	target := flag.String("defrag", "", "one endpoint to defragment after quorum checks")
	snapshot := flag.String("snapshot", "", "write an isolated snapshot to this path")
	dryRun := flag.Bool("dry-run", false, "check and record the plan without mutating the cluster")
	statePath := flag.String("state", "maintenance-state.json", "persistent idempotency state file")
	flag.Parse()
	st := state{Completed: map[string]record{}}
	if b, err := os.ReadFile(*statePath); err == nil {
		_ = json.Unmarshal(b, &st)
	}
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	eps := strings.Split(*endpoints, ",")
	cli, err := clientv3.New(clientv3.Config{Endpoints: eps, DialTimeout: 5 * time.Second})
	if err != nil {
		fail(err)
	}
	defer cli.Close()
	members, err := cli.MemberList(ctx)
	if err != nil {
		fail(err)
	}
	voters, healthy := 0, 0
	for _, m := range members.Members {
		if m.IsLearner {
			continue
		}
		voters++
		for _, ep := range m.ClientURLs {
			if _, err := cli.Maintenance.Status(ctx, ep); err == nil {
				healthy++
				break
			}
		}
	}
	if healthy*2 <= voters {
		recordJSON(record{"quorum-check", "", false, fmt.Sprintf("healthy voters %d/%d", healthy, voters)})
		fail(fmt.Errorf("quorum safety check failed"))
	}
	if *target != "" {
		if r, ok := st.Completed["defrag:"+*target]; ok {
			recordJSON(r)
			return
		}
		if (healthy-1)*2 <= voters {
			recordJSON(record{"defrag", *target, false, "defragmentation could remove the last safe voter"})
			fail(fmt.Errorf("refusing maintenance that risks quorum"))
		}
		recordJSON(record{"defrag", *target, true, "quorum checked"})
		if !*dryRun {
			if _, err := cli.Maintenance.Defragment(ctx, *target); err != nil {
				fail(err)
			}
		}
		st.Completed["defrag:"+*target] = record{"defrag", *target, true, "completed"}
		persist(*statePath, st)
	}
	if *snapshot != "" {
		if r, ok := st.Completed["snapshot:"+*snapshot]; ok {
			recordJSON(r)
			return
		}
		recordJSON(record{"snapshot", *snapshot, true, "isolated snapshot requested"})
		if !*dryRun {
			s, err := cli.SnapshotWithVersion(ctx)
			if err != nil {
				fail(err)
			}
			f, err := os.Create(*snapshot)
			if err != nil {
				fail(err)
			}
			_, err = io.Copy(f, s.Snapshot)
			_ = f.Close()
			_ = s.Snapshot.Close()
			if err != nil {
				fail(err)
			}
		}
		st.Completed["snapshot:"+*snapshot] = record{"snapshot", *snapshot, true, "completed"}
		persist(*statePath, st)
	}
}

func recordJSON(r record) { b, _ := json.Marshal(r); fmt.Println(string(b)) }
func fail(err error)      { fmt.Fprintln(os.Stderr, err); os.Exit(1) }
func persist(path string, st state) {
	b, _ := json.MarshalIndent(st, "", "  ")
	tmp := path + ".tmp"
	if err := os.WriteFile(tmp, b, 0600); err == nil {
		_ = os.Rename(tmp, path)
	}
}
