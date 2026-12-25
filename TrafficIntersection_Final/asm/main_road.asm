;=====================================================================
; main_road.asm  -  DMC8 #1  MAIN ROAD CONTROLLER (North-South)
; Smart Traffic Intersection Controller
; Port map: inputs 00h-02h, outputs 03h-06h
;   OA 03h NS vehicle lights   OB 04h NS pedestrian lights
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
DIRECTION_NS  EQU 01h

PHASE_RED     EQU 00h
PHASE_GREEN   EQU 01h
PHASE_YELLOW  EQU 02h

MODE_NORMAL   EQU 00h
MODE_HEAVY    EQU 01h
MODE_EMERG    EQU 02h

GREEN_NORMAL  EQU 02h
GREEN_HEAVY   EQU 02h
YELLOW_TIME   EQU 01h
RED_MIN       EQU 01h

;----------------------------- VARIABLES -----------------------------
PHASE_STATE   EQU 8000h
PHASE_COUNT   EQU 8001h
GREEN_COUNT   EQU 8002h
YELLOW_CNT    EQU 8003h
MODE_FLAG     EQU 8010h
PERM_STATE    EQU 8011h
EMERG_COUNT   EQU 8020h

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
        XOR A
        LD  (PHASE_STATE),A
        LD  (MODE_FLAG),A
        LD  (PERM_STATE),A
        LD  (EMERG_COUNT),A
        LD  A,RED_MIN
        LD  (PHASE_COUNT),A
        LD  A,GREEN_NORMAL
        LD  (GREEN_COUNT),A
        LD  A,YELLOW_TIME
        LD  (YELLOW_CNT),A
        CALL LIGHT_RED
        JP   MAIN

;==================== SENSOR POLLING =================================
READ_SENSOR:
        LD  A,(GREEN_COUNT)
        CP  GREEN_HEAVY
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
