class RscControlsGroup;
class RscEdit;
class RscEditMulti;
class ctrlToolbox;

class RscDisplayAttributes {
    class Controls {
        class Background;
        class Title;
        class Content: RscControlsGroup {
            class controls;
        };
        class ButtonOK;
        class ButtonCancel;
    };
};

class GVAR(RscZeusMessage): RscDisplayAttributes {
    onLoad = QUOTE([ARR_3('onLoad',_this,QQGVAR(RscZeusMessage))] call ACEFUNC(zeus,zeusAttributes));
    onUnload = QUOTE([ARR_3('onUnload',_this,QQGVAR(RscZeusMessage))] call ACEFUNC(zeus,zeusAttributes));
    class Controls: Controls {
        class Background: Background {};
        class Title: Title {};
        class Content: Content {
            class Controls {
                class zeusMessage: RscControlsGroupNoScrollbars {
                    onSetFocus = QUOTE(call FUNC(ui_zeusMessage));
                    idc = 93530;
                    x = 0;
                    y = 0;
                    w = QUOTE(W_PART(26));
                    h = QUOTE(H_PART(9.4));
                    class controls {
                        class RecipientsLabel: RscText {
                            idc = -1;
                            text = CSTRING(ZeusMessage_Recipients);
                            x = 0;
                            y = 0;
                            w = QUOTE(W_PART(26));
                            h = QUOTE(H_PART(1));
                            colorBackground[] = {0, 0, 0, 0.5};
                        };
                        class RecipientsUnit: ctrlToolbox {
                            idc = 93531;
                            x = 0;
                            y = QUOTE(H_PART(1));
                            w = QUOTE(W_PART(26));
                            h = QUOTE(H_PART(1));
                            rows = 1;
                            columns = 4;
                            strings[] = {CSTRING(ZeusMessage_Unit), CSTRING(ZeusMessage_Group), CSTRING(ZeusMessage_Side), CSTRING(ZeusMessage_All)};
                        };
                        class RecipientsGround: RecipientsUnit {
                            idc = 93532;
                            columns = 5;
                            strings[] = {"$STR_WEST", "$STR_EAST", "$STR_guerrila", "$STR_Civilian", CSTRING(ZeusMessage_All)};
                        };
                        class SenderLabel: RecipientsLabel {
                            text = CSTRING(ZeusMessage_Sender);
                            tooltip = CSTRING(ZeusMessage_Sender_Tooltip);
                            y = QUOTE(H_PART(2.2));
                            w = QUOTE(W_PART(10));
                        };
                        class Sender: RscEdit {
                            idc = 93533;
                            x = QUOTE(W_PART(10.1));
                            y = QUOTE(H_PART(2.2));
                            w = QUOTE(W_PART(15.9));
                            h = QUOTE(H_PART(1));
                            autocomplete = "";
                        };
                        class TextLabel: RecipientsLabel {
                            text = CSTRING(ZeusMessage_Text);
                            y = QUOTE(H_PART(3.3));
                        };
                        class Text: RscEditMulti {
                            idc = 93534;
                            x = QUOTE(pixelW);
                            y = QUOTE(H_PART(4.4));
                            w = QUOTE(W_PART(26) - 2 * pixelW);
                            h = QUOTE(H_PART(4.9));
                            sizeEx = QUOTE(H_PART(0.9));
                            autocomplete = "";
                        };
                    };
                };
            };
        };
        class ButtonOK: ButtonOK {};
        class ButtonCancel: ButtonCancel {};
    };
};
