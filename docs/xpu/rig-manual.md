# Hardware host manual

The generic operating procedure for the hardware host where validation legs
run: two Intel Arc Pro B70 cards in one Linux host with Docker and the Intel
compute stack. Machine-local facts (the address, how credentials are
supplied, the name of the reference engine's container, the restore script's
path) live only in the untracked `CLAUDE.local.md` at the repository root and
in the untracked `tools/vllm-xpu/leak_sweep.local`. This page stays
address-free so it can be tracked.

The law behind the procedure is L18 in [rules.md](rules.md); the reasons for
its individual steps are the measured classes in [trap-laws.md](trap-laws.md).

## Roles

- **The reference engine.** The engine the host serves when no leg is
  running. It owns the serving port and stays up unless a leg needs the
  device. Until this fork's first certificate it is the predecessor's last
  certified image; afterwards it is the fork's latest certified image.
- **The fork engine.** A container from the image under test, started by the
  leg's runner with the posture under test as plain engine arguments.
- **The leg runner.** A script under `tools/vllm-xpu/` that boots the fork
  engine, runs a battery, writes the evidence to a leg directory on the
  host, and closes with a chain decision.
- **The chain.** The sequence of legs that share the device without a round
  trip through the reference engine.

## Before any leg

1. No leg is running. A leg is never killed or interrupted mid-flight: check
   the runner processes and the last line of the latest leg log first.
1. The checkout is clean and the runner's bytes are the committed bytes.
1. The image under test exists on the host under the expected tag, built
   from the committed tree ([build.md](build.md)).
1. The runner passed its whole-runner twin, proven both ways and green twice
   ([validation.md](validation.md)).
1. The device is healthy: the device monitor shows free memory and no
   fault, and the kernel log shows no GPU fault since the last restore.

## Shipping and launching

- The host is reached through `VLLM_TEST_XPU_HOST` (`user@host`), read from
  the environment on each call; a runner has no default for it and never
  writes the value into a tracked file
  ([registry/env-registry.md](registry/env-registry.md)).
- Ship the runner and its files in one call and verify the checksum on both
  ends before anything is launched. Launch in a separate call: a launch
  issued in the same call as the ship can start before the last byte lands.
- Pre-create the log directory on the host; launch detached with the
  standard streams written to files; record the process id and the launch
  time from the host.
- Never edit a runner while it runs. A shell reads its script by offset; an
  edit moves the bytes under it and kills it at a stale offset.
- Mask the host's address in anything copied into the checkout
  ([validation.md](validation.md), redaction).

## The hot chain

One serving engine at a time. What happens at a leg's close depends on the
next leg:

| Situation | Action |
| --------- | ------ |
| Same image, same posture, healthy engine, next leg is a battery | Reuse the live engine: re-prove identity, posture, and GPU health on it; account for the state it carries (filled caches, warmed kernels) in the bank |
| Same image, new posture, or a new image | Stop the fork engine, wait for the device to be free, settle, boot the next |
| Next leg is a measurement | Always a fresh boot; a measurement never reuses an engine |
| No ready successor | Restore the reference engine at close (the runner's exit-trap default) |
| A GPU fault class, an engine wedge, or the incumbent is needed | Restore the reference engine through the clean restore recipe |

The quiesce wait before every boot: poll device memory until it is free
(bounded, a few seconds apart), then a settle period of a minute before the
boot. A fresh restore boot is never stopped inside its first minutes: a
young engine can still hold a lock that a later boot would wait on forever.

Overnight, the fork engine may stay up when the chain continues on it the
next session, under a liveness proof at close (health plus one real
generation) and a GPU-health and identity gate on the live engine before
reuse. A dead or wedged engine at any check leads to the restore path.

## After a killed engine

When a fork engine container is removed without a clean stop:

1. Delete its stale lock-only directories from the host's temporary
   directory (a directory holding only a lock file); a later boot waits on
   such a lock until the engine watchdog ends it.
1. Let the device settle before the next boot; if the next boot stalls,
   fail fast and retry once.

## GPU fault classes

Device lost, hang, out of memory, and a kernel fault (a device reset in the
kernel log). The response is always the same sequence:

1. Stop the fork engine; capture the kernel events and the engine log.
1. Restore the reference engine through the clean recipe; its boot is the
   GPU health proof.
1. Bank the leg red with the fault evidence.
1. Analyze the cause from the bytes before anything is changed
   ([rules.md](rules.md) L8).

## The clean restore recipe

1. Restart the reference engine's container.
1. Delete the stale lock-only directories.
1. Wait for the device to be free.
1. Serve, then poll the identity endpoint (`/v1/models`) until it names the
   reference model. `/health` alone proves nothing: whatever process holds
   the port answers it.
1. One real generation through the reference model.

## The close of a leg

1. The runner writes its chain decision (`restore` or `continue`) and the
   close time as its last marker.
1. Copy the leg directory from the host and verify the checksum of every
   file on both ends. A case-insensitive checkout collapses case-distinct
   file names into one; fetch such files under distinct names.
1. Census the logs for address classes, mask them, write the redaction note,
   build the bank with its manifest last ([validation.md](validation.md)).
1. Run the gates and commit the bank with the leg's patches and write-up.

## Identities, ports, and probes

- The serving port belongs to one engine; every identity gate reads
  `/v1/models`.
- A GPU probe never runs inside the serving container: an extra process on
  the device perturbs the engine under test. Probe from a separate container
  or from the host.
- Worker processes rename themselves and evade name searches; find what
  holds the device by scanning the render node file descriptors of the
  processes on the host.
- A process that answers `kill -0` may be a zombie; check its state in the
  process table before trusting a liveness check.
