PROGRAM main
  VAR
    Start_Cmd : BOOL AT %QX0.0;
    Stop_Cmd : BOOL AT %QX0.1;
    Hold_Cmd : BOOL AT %QX0.2;
    Reset_Cmd : BOOL AT %QX0.3;
    Fault_Inject : BOOL AT %QX0.4;
    State : UINT AT %MW0;
    Part_Count : UINT AT %MW1;
    Reject_Count : UINT AT %MW2;
    Cycle_Time_ms : UINT AT %MW3;
    Fault_Code : UINT AT %MW4;
    Ideal_Cycle_ms : UINT AT %MW5 := 1000;
    Start_Timer_ms : UDINT;
    Cycle_Timer_ms : UDINT;
    Sim_Step : UDINT;
  END_VAR

(* State codes (project.txt section 4):
   0 = Idle, 1 = Starting, 2 = Execute, 3 = Held, 4 = Aborted *)

IF Stop_Cmd THEN
  State := 0;
  Start_Timer_ms := 0;
  Cycle_Timer_ms := 0;
  Cycle_Time_ms := 0;
  Fault_Code := 0;
ELSIF Fault_Inject AND (State <> 4) THEN
  State := 4;
  Fault_Code := 1;
  Start_Timer_ms := 0;
  Cycle_Timer_ms := 0;
ELSE
  CASE State OF
    0: (* Idle *)
      Fault_Code := 0;
      Start_Timer_ms := 0;
      Cycle_Timer_ms := 0;
      IF Start_Cmd THEN
        State := 1;
      END_IF;

    1: (* Starting - 2000 ms = 2 s timer *)
      Start_Timer_ms := Start_Timer_ms + 20;
      IF Start_Timer_ms >= 2000 THEN
        Start_Timer_ms := 0;
        Cycle_Timer_ms := 0;
        State := 2;
      END_IF;

    2: (* Execute *)
      IF Hold_Cmd THEN
        State := 3;
      ELSE
        IF Ideal_Cycle_ms = 0 THEN
          Ideal_Cycle_ms := 1000;
        END_IF;

        Cycle_Timer_ms := Cycle_Timer_ms + 20;
        IF Cycle_Timer_ms >= Ideal_Cycle_ms THEN
          Cycle_Time_ms := Cycle_Timer_ms;
          Cycle_Timer_ms := 0;
          Sim_Step := Sim_Step + 1;

          (* ~1 in 20 parts (5%) goes to Reject_Count; rest go to Part_Count *)
          IF (Sim_Step MOD 20) = 0 THEN
            Reject_Count := Reject_Count + 1;
          ELSE
            Part_Count := Part_Count + 1;
          END_IF;
        END_IF;
      END_IF;

    3: (* Held *)
      IF Start_Cmd THEN
        State := 2;
      END_IF;

    4: (* Aborted *)
      IF Reset_Cmd THEN
        Fault_Code := 0;
        Start_Timer_ms := 0;
        Cycle_Timer_ms := 0;
        State := 0;
      END_IF;
  END_CASE;
END_IF;

END_PROGRAM