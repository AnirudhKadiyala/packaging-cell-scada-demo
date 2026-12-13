# Packaging-Cell SCADA Demo

A simulated packaging cell controlled by a soft PLC and monitored from an Ignition SCADA gateway. Built to practice real integration work end to end: PLC logic, industrial communications, tag architecture, alarming, historian trends, an operator screen, and commissioning-style documentation.

**Status:** in progress. Working end to end today: PLC logic, Modbus link, Ignition tag layer, alarms, an operator screen with a live reject rate, and a History page with a trend chart. SQL downtime logging and OEE are next.

![Operator screen showing the line running](media/vision-state-running.png)

## What it does

- A PLC program simulates a packaging line (infeed, station, reject gate, outfeed) with five PackML-style states, part counting, about 5% simulated rejects, and an injectable fault.
- Ignition reads and writes the PLC over Modbus TCP through a reusable `Line` template (UDT), so adding another line means adding another instance.
- An operator screen (Ignition Vision) shows a color-coded state banner, live part and reject counts, a live reject-rate percentage, an alarm table, Start / Hold / Stop / Reset buttons, and a fault-injection switch.
- A History page shows a trend chart of part counts from the tag historian.
- Faults latch: after a fault the line stays Aborted until an operator presses Reset, as in a real machine.
- Planned on top: SQL downtime logging and an OEE (Overall Equipment Effectiveness) calculation.

## Screenshots

| Running | Held, alarm raised | Aborted, alarm raised | History trend |
| --- | --- | --- | --- |
| ![Running](media/vision-state-running.png) | ![Held too long alarm](media/vision-alarm-held-too-long.png) | ![Aborted alarm](media/vision-alarm-aborted.png) | ![History trend](media/vision-history-trend.png) |

## Architecture

```
[Simulated process in PLC logic]
            |
 [OpenPLC Runtime v4, in Docker] <--- Modbus TCP (port 502) ---> [Ignition gateway]
            ^                                                    |-- Vision operator screen
            | HTTPS (port 8443)                                  |-- Alarm pipeline
   OpenPLC Editor v4                                             |-- Tag historian
                                                                 |-- SQL database (downtime logging planned)
                                                                 |-- Python scripting (planned)
```

The OpenPLC runtime runs in a Docker container on the same Windows PC, with ports 8443 (Editor connection) and 502 (Modbus) published to the host.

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

Tags live under `Packaging_Cell/Line01`, an instance of the `Line` UDT.

- UDT definition, with OPC paths, alarms, and history settings: [`ignition/udt-line.json`](ignition/udt-line.json)
- Full Ignition project export (Vision windows and settings): [`ignition/Packaging_Cell_ignition-project.zip`](ignition/Packaging_Cell_ignition-project.zip)

To rebuild: import the UDT, create a folder `Packaging_Cell`, and add an instance named `Line01` of type `Line`.

## Alarms

Alarms are defined on the `State` tag inside the UDT, so every line created from the template inherits them.

| Alarm | Condition | Priority | Notes |
| --- | --- | --- | --- |
| Aborted | State = 4 | Critical | Stays active until the fault clears and Reset is pressed |
| Held_too_Long | State = 3 | Low | 30 second on-delay for demos; a production setting would be about 5 minutes |

Planned: loss of communication with the PLC, and a reject-rate alarm.

## OEE

- Availability = run time / planned production time
- Performance = (ideal cycle time x total parts) / run time
- Quality = good parts / total parts
- OEE = Availability x Performance x Quality

## Roadmap

- [x] PLC logic with five PackML-style states
- [x] Modbus TCP link and tested two-way control
- [x] `Line` UDT and `Line01` instance, UDT export
- [x] Alarms: Aborted and Held too long
- [x] Operator screen in Ignition Vision, with live reject rate
- [x] Historian trends and a History page with a trend chart
- [ ] Alarms: communication loss and reject rate
- [ ] SQL downtime and count logging, OEE script
- [ ] Roles, audit log, requirements traceability, executed FAT/SAT
- [ ] Perspective version of the operator screen
- [ ] Port of the state machine to Rockwell (Connected Components Workbench, then Studio 5000)
- [ ] Pump-station node

## Repository layout

```
plc/        OpenPLC project and Structured Text source
ignition/   UDT export and Ignition project export
database/   SQL schema
docs/       Requirements, test procedures, drawings, diagrams
media/      Screenshots and demo video
```

## How to run

*Fill in as the build stabilizes:*

1. Start the OpenPLC Runtime v4 Docker container (ports 8443 and 502 published), then connect to it from OpenPLC Editor v4 at `127.0.0.1:8443`.
2. Upload the program from `plc/`, enable the Modbus server, and run.
3. In Ignition, add a Modbus TCP device named `OpenPLC_Cell` pointing at the runtime on port 502, import the UDT from `ignition/udt-line.json`, and create the `Line01` instance.
4. Import the project export from `ignition/` to get the operator screen and History page. Tag history needs a database connection configured in the gateway.

Ignition runs in trial mode for development, which resets every two hours.

## Limitations

Simulated process only. No real plant I/O, safety logic, or redundancy. Single gateway. Counters are 16-bit and wrap past 32,767.

## Author

Anirudh Kadiyala, MSIT student, building toward controls and SCADA work.

## License

MIT, see `LICENSE` once added.
