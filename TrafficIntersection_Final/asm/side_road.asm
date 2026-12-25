;=====================================================================
; side_road.asm  -  DMC8 #2  SIDE ROAD CONTROLLER (East-West)
; Smart Traffic Intersection Controller
; Port map: inputs 00h-02h, outputs 03h-06h
;   OA 03h EW vehicle lights   OB 04h EW pedestrian lights
;   OC 05h interlock bus       OD 06h interlock strobe (REQ)
;=====================================================================

;----------------------------- CONSTANTS -----------------------------
RED           EQU 01h
YELLOW        EQU 02h
GREEN         EQU 04h
PED_RED       EQU 01h
PED_GREEN     EQU 02h

CMD_REQ_PERM  EQU 01h
CMD_REL_PERM  EQU 02h
CMD_EMERGENCY EQU 03h
DIRECTION_EW  EQU 02h

PHASE_RED     EQU 00h
PHASE_GREEN   EQU 01h
PHASE_YELLOW  EQU 02h

MODE_NORMAL   EQU 00h
MODE_HEAVY    EQU 01h
MODE_EMERG    EQU 02h

GREEN_NORMAL  EQU 02h
GREEN_PED     EQU 02h
YELLOW_TIME   EQU 01h
RED_MIN       EQU 01h

;----------------------------- VARIABLES -----------------------------
PHASE_STATE   EQU 9000h
PHASE_COUNT   EQU 9001h
GREEN_COUNT   EQU 9002h
YELLOW_CNT    EQU 9003h
MODE_FLAG     EQU 9010h
PERM_STATE    EQU 9011h
EMERG_COUNT   EQU 9020h
PED_REQUEST   EQU 9021h

;============================== ENTRY ===============================
        ORG 0000h
        LD  SP,0FFFFh
        JP  INIT

;============================ MAIN LOOP ==============================
MAIN:
        CALL READ_SENSOR
        CALL RUN_PHASE
        JP   MAIN

;============================ INITIALISE =============================
INIT:
        LD  A,PHASE_GREEN
        LD  (PHASE_STATE),A
        XOR A
        LD  (MODE_FLAG),A
        LD  (PERM_STATE),A
        LD  (EMERG_COUNT),A
        LD  (PED_REQUEST),A
        LD  A,RED_MIN
        LD  (PHASE_COUNT),A
        LD  A,GREEN_NORMAL
        LD  (GREEN_COUNT),A
        LD  A,YELLOW_TIME
        LD  (YELLOW_CNT),A
        CALL LIGHT_GREEN
        JP   MAIN

;==================== SENSOR POLLING =================================
READ_SENSOR:
        LD  A,(GREEN_COUNT)
        CP  GREEN_PED
        JP  NC,RS_DONE
        INC A
        LD  (GREEN_COUNT),A
RS_DONE:
        RET

;==================== PHASE STATE MACHINE ============================
RUN_PHASE:
        LD  A,(PHASE_STATE)
        CP  PHASE_RED
        JP  Z,PH_RED
        CP  PHASE_GREEN
        JP  Z,PH_GREEN
        JP  PH_YELLOW

PH_RED:
        CALL LIGHT_RED
        LD  A,(PHASE_COUNT)
        DEC A
        LD  (PHASE_COUNT),A
        JP  NZ,PH_RED_WAIT
        LD  A,PHASE_GREEN
        LD  (PHASE_STATE),A
        LD  A,(GREEN_COUNT)
        LD  (PHASE_COUNT),A
        CALL LIGHT_GREEN
PH_RED_WAIT:
        RET

PH_GREEN:
        CALL LIGHT_GREEN
        LD  A,(PHASE_COUNT)
        DEC A
        LD  (PHASE_COUNT),A
        JP  NZ,PH_GREEN_DONE
        LD  A,PHASE_YELLOW
        LD  (PHASE_STATE),A
        LD  A,(YELLOW_CNT)
        LD  (PHASE_COUNT),A
        CALL LIGHT_YELLOW
PH_GREEN_DONE:
        RET

PH_YELLOW:
        CALL LIGHT_YELLOW
        LD  A,(PHASE_COUNT)
        DEC A
        LD  (PHASE_COUNT),A
        JP  NZ,PH_YELLOW_DONE
        LD  A,PHASE_RED
        LD  (PHASE_STATE),A
        LD  A,RED_MIN
        LD  (PHASE_COUNT),A
        LD  A,GREEN_NORMAL
        LD  (GREEN_COUNT),A
        CALL LIGHT_RED
PH_YELLOW_DONE:
        RET

;==================== LIGHT OUTPUTS ==================================
LIGHT_RED:
        LD  A,RED
        OUT (03h),A
        LD  A,PED_RED
        OUT (04h),A
        LD  A,00h               ; interlock flag low
        OUT (04h),A
        RET

LIGHT_GREEN:
        LD  A,GREEN
        OUT (03h),A
        LD  A,PED_GREEN
        OUT (04h),A
        LD  A,80h               ; interlock flag: I am green
        OUT (04h),A
        RET

LIGHT_YELLOW:
        LD  A,YELLOW
        OUT (03h),A
        LD  A,PED_RED
        OUT (04h),A
        LD  A,00h               ; interlock flag low
        OUT (04h),A
        RET
