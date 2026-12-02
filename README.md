# VPS Health Check

A lightweight Bash utility for checking the basic health of Linux VPS
instances and generating diagnostic reports.

## Features

-   CPU load average normalized by the number of CPU cores
-   RAM usage monitoring
-   Root filesystem usage monitoring
-   Failed systemd services detection
-   Docker availability check
-   Docker version and container statistics
-   Overall health status: `OK`, `WARNING`, or `CRITICAL`
-   Timestamped diagnostic reports

## Requirements

-   Linux
-   Bash
-   Standard Linux utilities: `awk`, `free`, `df`, `date`, `hostname`,
    and `nproc`
-   `systemctl` for systemd service checks
-   Docker CLI (optional)

## Installation

Clone the repository:

``` bash
git clone git@github.com:DLgipp/vps-health-check.git
cd vps-health-check
```

Make the script executable:

``` bash
chmod +x health-check.sh
```

## Usage

Run the health check:

``` bash
./health-check.sh
```

The script displays diagnostic information in the terminal and saves a
report in the `reports/` directory.

Example report filename:

``` text
reports/health-2026-12-02_12-14-43.log
```

## Monitored Metrics

  Metric                    Warning   Critical
  ----------------------- --------- ----------
  CPU load per core             1.0        2.0
  RAM usage                     80%        90%
  Root filesystem usage         80%        90%

### CPU

The script reads the 1-minute load average and divides it by the number
of available CPU cores. This provides a normalized load value that can
be compared across systems with different CPU counts.

### Memory

RAM usage is calculated using `MemTotal` and `MemAvailable` from
`/proc/meminfo`.

### Disk

The script checks the usage percentage of the root filesystem (`/`).

### Systemd

The script checks for failed systemd services. In WSL environments, this
check is skipped because service states may not accurately represent the
behavior of a regular Linux server.

### Docker

If Docker is installed and its daemon is accessible, the script reports:

-   Docker server version
-   Number of running containers
-   Total number of containers

Docker is optional. If it is unavailable, the check is reported as
`N/A`.

## Health Status

The overall status is determined by the results of the completed checks.

  Status       Description
  ------------ ------------------------------------------
  `OK`         No threshold violations detected
  `WARNING`    At least one warning threshold exceeded
  `CRITICAL`   At least one critical threshold exceeded

`CRITICAL` takes precedence over `WARNING`.

## Configuration

Monitoring thresholds can be changed at the beginning of
`health-check.sh`:

``` bash
DISK_WARNING=80
DISK_CRITICAL=90

RAM_WARNING=80
RAM_CRITICAL=90

LOAD_WARNING=1.0
LOAD_CRITICAL=2.0
```

RAM and disk thresholds are percentages. CPU thresholds represent load
average per CPU core.

## Limitations

-   This is a basic diagnostic utility, not a full monitoring system.
-   CPU load average is not the same as CPU utilization.
-   Only the root filesystem is checked.
-   Docker container health status is not inspected.
-   The script does not install updates, restart services, modify system
    configuration, or perform automatic repairs.
-   Thresholds are static and may need adjustment for specific
    workloads.

## Compatibility

Designed for Linux systems with Bash and standard GNU/Linux utilities.

Tested in Ubuntu 26.04 under WSL2. Testing under WSL2 does not replace
testing on a real VPS.

## Project Status

Initial development version.

Planned improvements:

-   Configurable monitoring thresholds
-   More detailed service checks
-   Additional filesystem checks
-   Optional notifications
-   Compatibility testing across Linux distributions

## License

MIT License
