// Other addons and missions can add their own applications here, see the wiki
class ZRN_Phone_Apps {
    class ZRN_Snake {
        displayName = CSTRING(Snake);
        directionKeys = 1;
        detail = QUOTE(call FUNC(getSnakeBest));
        onOpen = QUOTE(call FUNC(openSnake));
        onKey = QUOTE(call FUNC(pressSnakeKey));
        onDraw = QUOTE(call FUNC(drawSnake));
        onClose = QUOTE(call FUNC(pauseSnake));
    };
    class ZRN_Alarm {
        displayName = CSTRING(Alarm);
        detail = QUOTE([ARR_2(GVAR(device),CLOCK_ALARM)] call FUNC(getAlarmText));
        onKey = QUOTE([ARR_2(_this select 0,CLOCK_ALARM)] call FUNC(pressClockKey));
        onDraw = QUOTE([CLOCK_ALARM] call FUNC(drawClock));
    };
    class ZRN_Timer: ZRN_Alarm {
        displayName = CSTRING(Timer);
        detail = QUOTE([ARR_2(GVAR(device),CLOCK_TIMER)] call FUNC(getAlarmText));
        onKey = QUOTE([ARR_2(_this select 0,CLOCK_TIMER)] call FUNC(pressClockKey));
        onDraw = QUOTE([CLOCK_TIMER] call FUNC(drawClock));
    };
    class ZRN_RealTime: ZRN_Alarm {
        displayName = CSTRING(RealTime);
        detail = QUOTE([ARR_2(GVAR(device),CLOCK_REAL)] call FUNC(getAlarmText));
        onKey = QUOTE([ARR_2(_this select 0,CLOCK_REAL)] call FUNC(pressClockKey));
        onDraw = QUOTE([CLOCK_REAL] call FUNC(drawClock));
    };
};
