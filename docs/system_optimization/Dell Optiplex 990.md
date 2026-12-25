# System Performance Recommendations Spec

## Problem Statement

The system (Dell OptiPlex 990, i3-2120, 9.6GB RAM, 250GB HDD, Devuan 6) feels slow and unresponsive. Disk I/O is the dominant bottleneck at 13.55% iowait. Swap is undersized (255MB on a 10GB system), compression uses the slow lzo algorithm, and the GNOME desktop on X11 consumes excessive resources on a 2-core CPU. The goal is to improve overall speed and responsiveness while maintaining stability.

## Solution

Apply a layered set of software and configuration changes: enlarge and compress swap (zram), upgrade zswap compression to zstd, tune the HDD I/O scheduler and readahead, reduce I/O pressure (apt cache, journal), install responsiveness tools (irqbalance, preload), and lighten the desktop environment. Each change must be reversible and verifiable via before/after metrics.

## User Stories

1. As a user, I want faster app launch times, so that I can work without waiting.
2. As a user, I want lower disk I/O wait, so that the system feels responsive during heavy file operations.
3. As a user, I want swap to not thrash the HDD, so that memory pressure doesn't freeze the system.
4. As a user, I want compressed in-RAM swap (zram), so that paging avoids disk entirely when possible.
5. As a user, I want zswap to use a modern compressor (zstd), so that swap compression/decompression is faster.
6. As a user, I want the I/O scheduler tuned for an HDD, so that desktop I/O stays fair under load.
7. As a user, I want increased readahead, so that sequential reads are faster.
8. As a user, I want apt cache cleared, so that disk space and I/O are freed.
9. As a user, I want journal logs bounded, so that they don't grow unbounded.
10. As a user, I want irqbalance running, so that interrupts spread across all 4 threads.
11. As a user, I want preload caching frequent apps in RAM, so that HDD-bound launches speed up.
12. As a user, I want GNOME animations disabled, so that the UI is snappier on 2 cores.
13. As a user, I want file indexing disabled, so that background I/O doesn't compete with my work.
14. As a user, I want swappiness lowered, so that the kernel prefers RAM over paging to disk.
15. As a user, I want a larger swapfile as fallback, so that OOM is less likely.
16. As a user, I want to verify each change with before/after metrics, so that I know what actually helped.

## Implementation Decisions

- **Swap sizing**: Increase /swapfile from 255MB to 4GB; add a second 4GB swapfile. Total ~8GB swap on 10GB RAM.
- **Swappiness**: Set `vm.swappiness=10` via `/etc/sysctl.d/99-swap.conf` (HDD-friendly; default 60 too aggressive for rotational media).
- **zram**: Install `zram-tools`, configure `/etc/default/zramswap` with zstd compressor and 50% of RAM (≈5GB). Replaces reliance on disk swap.
- **zswap**: Switch compressor from lzo to zstd; requires `modprobe zstd`. Or disable zswap in favor of zram (cleaner on HDD). Decision: enable zram, disable zswap to avoid double compression.
- **I/O scheduler**: Change `/sys/block/sda/queue/scheduler` from mq-deadline to bfq; persist via udev rule or kernel cmdline.
- **Readahead**: `blockdev --setra 1024 /dev/sda`.
- **Mount options**: Already `noatime` on / and /home ✓. Keep.
- **apt cache**: `apt clean` frees 2.8GB (safe, re-downloadable).
- **Journal**: `journalctl --vacuum-size=100M`.
- **irqbalance**: Install and enable service.
- **preload**: Install and enable service.
- **GNOME**: Disable animations via gsettings; mask tracker-miner-fs/extract/store.
- **CPU governor**: Keep schedutil (default). Optional: performance on AC.
- **Kernel cmdline**: Already has `mitigations=off`, `zswap.enabled=1`. Add `elevator=bfq` if not using udev.
- **Root access required**: All kernel/module/sysctl changes need sudo. User-level changes limited to closing heavy apps and clearing browser cache.

## Testing Decisions

- Baseline metrics captured before changes: `iostat -x 1 5` (%util, await on sda), `free -h`, boot time.
- After each change, re-run metrics and compare.
- Test external behavior only: system responsiveness (app launch time, UI smoothness), not internal implementation.
- Verify stability: no crashes, no OOM kills, swap usage stays within limits under normal load.
- Regression check: run the same workload before/after and confirm improvement or no regression.

## Out of Scope

- Hardware upgrades (SSD replacement, RAM expansion, CPU swap).
- Kernel recompilation or custom kernels.
- Replacing the desktop environment entirely (only tuning GNOME; switching DEs is a separate decision).
- Network or GPU performance (no dedicated GPU present).
- Any changes requiring physical access or BIOS modification.

## Further Notes

- HDD is the single biggest bottleneck; software tuning helps but cannot match SSD performance. An SSD upgrade would yield the largest single improvement.
- All changes are reversible: keep original config backups before applying.
- Apply changes incrementally, one at a time, verifying stability after each.
- The 3 running opencode instances (one with 7GB VSZ) are the biggest immediate RAM saver — close unused ones.