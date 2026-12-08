# Packaging-Cell SCADA Demo

A simulated packaging cell controlled by a soft PLC and monitored from an Ignition SCADA gateway. Built to practice real integration work end to end: PLC logic, industrial communications, tag architecture, alarming, historian trends, an operator screen, and commissioning-style documentation.

**Status:** in progress. The PLC logic, Modbus connection, and Ignition tag layer are working. Alarms, history, and the operator screen are being built next.

![Line01 live in Ignition](media/ignition-tag-browser-line01-live.png)

*Replace the file name above with your actual screenshot name in `media/`.*

## What it does

- A PLC program simulates a packaging line (infeed, station, reject gate, outfeed) with five PackML-style states, part counting, about 5% simulated rejects, and an injectable fault.
- Ignition reads and writes the PLC over Modbus TCP through a reusable `Line` template (UDT), so adding another line means adding another instance.
- Planned on top: alarm pipeline, historian trends, a Perspective operator screen, SQL downtime logging, and an OEE (Overall Equipment Effectiveness) calculation.

## Architecture

```
[Simulated process in PLC logic]
            |
     [OpenPLC Runtime v4] <--- Modbus TCP (port 502) ---> [Ignition gateway]
            ^                                               |-- Perspective HMI
            |                                               |-- Tag historian
   OpenPLC Editor v4                                        |-- Alarm pipeline
                                                            |-- SQL database
                                                            |-- Python scripting
```

## State model

| Value | State | Notes |
| --- | --- | --- |
| 0 | Idle | Waiting for Start |
| 1 | Starting | 2 second timer, then Execute |
| 2 | Execute | Produces a part every `Ideal_Cycle_ms` |
| 3 | Held | Paused by Hold, resumes on Start |
| 4 | Aborted | Entered on any fault, cleared by Reset |

Transitions: Idle to Starting on Start. Starting to Execute after 2 s, or back to Idle on Stop. Execute to Held on Hold, and Held back to Execute on Start. Execute or Held to Idle on Stop. Any state to Aborted on a fault, and Aborted to Idle on Reset.

## Modbus register map

| Address | Name | Type | Description |
| --- | --- | --- | --- |
| 00001 | Start_Cmd | Coil | Start the line |
| 00002 | Stop_Cmd | Coil | Stop the line |
| 00003 | Hold_Cmd | Coil | Hold the line |
| 00004 | Reset_Cmd | Coil | Clear an abort |
| 00005 | Fault_Inject | Coil | Force a fault (demo and testing) |
| 40001 | State | Int16 | 0-4, see state model |
| 40002 | Part_Count | Int16 | Good parts |
| 40003 | Reject_Count | Int16 | Rejected parts |
| 40004 | Cycle_Time_ms | Int16 | Actual cycle time |
| 40005 | Fault_Code | Int16 | 0 none, 1 injected fault |
| 40006 | Ideal_Cycle_ms | Int16 | Setpoint, default 1000 |

The PLC, any simulator, and any future hardware port present this same map, so the Ignition project never changes.

## Ignition tag structure

Tags live under `Packaging_Cell/Line01`, an instance of the `Line` UDT. The tag export is in [`ignition/tags.json`](ignition/tags.json).

## OEE

- Availability = run time / planned production time
- Performance = (ideal cycle time x total parts) / run time
- Quality = good parts / total parts
- OEE = Availability x Performance x Quality

## Roadmap

- [x] PLC logic with five PackML-style states
- [x] Modbus TCP link and tested two-way control
- [x] `Line` UDT and `Line01` instance, tag export
- [ ] Alarms (critical on abort, low on long hold, comms loss, reject rate)
- [ ] Historian trends
- [ ] Perspective operator screen with Start, Stop, Hold, Reset
- [ ] SQL downtime and count logging, OEE script
- [ ] Roles, audit log, requirements traceability, executed FAT/SAT
- [ ] Port of the state machine to Rockwell (Connected Components Workbench, then Studio 5000)
- [ ] Pump-station node

## Repository layout

```
plc/        OpenPLC project and Structured Text source
ignition/   Tag export and Ignition project export
database/   SQL schema
docs/       Requirements, test procedures, drawings, diagrams
media/      Screenshots and demo video
```

## How to run

*Fill in as the build stabilizes:*

1. Start OpenPLC Runtime v4 and connect to it from OpenPLC Editor v4.
2. Upload the program from `plc/`, enable the Modbus server, and run.
3. In Ignition, add a Modbus TCP device pointing at the runtime on port 502, then import `ignition/tags.json`.

Ignition runs in trial mode for development, which resets every two hours.

## Limitations

Simulated process only. No real plant I/O, safety logic, or redundancy. Single gateway.

## Author

Anirudh Kadiyala, MSIT student, building toward controls and SCADA work.
[LinkedIn](https://www.linkedin.com/) *(replace with your profile link)*

## License

MIT, see `LICENSE` once added.
