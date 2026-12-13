with Interfaces; use Interfaces;

package body Portal.Desktop_Input with SPARK_Mode is
   function To_Key (VK : Native_Word) return Key;
   function To_I16 (U : Unsigned_16) return Integer_16;

   function X11_Modifiers (State : X11_Mask) return Modifiers is
     ((Shift => (State and 1) /= 0,
       Caps_Lock => (State and 2) /= 0,
       Ctrl => (State and 4) /= 0,
       Alt => (State and 8) /= 0,
       Super => (State and 64) /= 0));

   function Win32_Modifiers (Keys_Down : Key_State) return Modifiers is
     ((Shift => Keys_Down (Key_Left_Shift) or Keys_Down (Key_Right_Shift),
       Ctrl => Keys_Down (Key_Left_Ctrl) or Keys_Down (Key_Right_Ctrl),
       Alt => Keys_Down (Key_Left_Alt) or Keys_Down (Key_Right_Alt),
       Super => Keys_Down (Key_Left_Super) or Keys_Down (Key_Right_Super),
       Caps_Lock => Keys_Down (Key_Caps_Lock)));

   --  Begin moved Win32 key mapping.
   function To_Key (VK : Native_Word) return Key is
   begin
      case VK is
         when 16#41# .. 16#5A# => return Key'Val (Key'Pos (Key_A) + Natural (VK - 16#41#));
         when 16#30# .. 16#39# => return Key'Val (Key'Pos (Key_0) + Natural (VK - 16#30#));
         when 16#0D# => return Key_Return;
         when 16#1B# => return Key_Escape;
         when 16#08# => return Key_Backspace;
         when 16#09# => return Key_Tab;
         when 16#20# => return Key_Space;
         when 16#2D# => return Key_Insert;
         when 16#2E# => return Key_Delete;
         when 16#24# => return Key_Home;
         when 16#23# => return Key_End;
         when 16#21# => return Key_Page_Up;
         when 16#22# => return Key_Page_Down;
         when 16#25# => return Key_Left;
         when 16#27# => return Key_Right;
         when 16#26# => return Key_Up;
         when 16#28# => return Key_Down;
         when 16#70# .. 16#7B# => return Key'Val (Key'Pos (Key_F1) + Natural (VK - 16#70#));
         when 16#A0# => return Key_Left_Shift;
         when 16#A1# => return Key_Right_Shift;
         when 16#A2# => return Key_Left_Ctrl;
         when 16#A3# => return Key_Right_Ctrl;
         when 16#A4# => return Key_Left_Alt;
         when 16#A5# => return Key_Right_Alt;
         when 16#5B# => return Key_Left_Super;
         when 16#5C# => return Key_Right_Super;
         when 16#14# => return Key_Caps_Lock;
         when 16#60# .. 16#69# => return Key'Val (Key'Pos (Key_KP_0) + Natural (VK - 16#60#));
         when others => return Key_Unknown;
      end case;
   end To_Key;

   function To_Physical_Key
     (VK : Native_Word; L : Native_Word) return Key
   is
      Scan : constant Natural :=
        Natural ((L / 16#10000#) and 16#FF#);

      Extended : constant Boolean :=
        (L and 16#01000000#) /= 0;

      Code : constant Natural :=
        (if Extended then Scan + 256 else Scan);
   begin
      --  Pause and Print Screen have special scan sequences.
      if VK = 16#13# then
         return Key_Pause;
      elsif VK = 16#2C# then
         return Key_Print_Screen;
      end if;

      --  Fall back when no physical scancode is available.
      if Scan = 0 then
         return To_Key (VK);
      end if;

      case Code is

         --  Top letter row.
         when 16#10# => return Key_Q;
         when 16#11# => return Key_W;
         when 16#12# => return Key_E;
         when 16#13# => return Key_R;
         when 16#14# => return Key_T;
         when 16#15# => return Key_Y;
         when 16#16# => return Key_U;
         when 16#17# => return Key_I;
         when 16#18# => return Key_O;
         when 16#19# => return Key_P;

         --  Home letter row.
         when 16#1E# => return Key_A;
         when 16#1F# => return Key_S;
         when 16#20# => return Key_D;
         when 16#21# => return Key_F;
         when 16#22# => return Key_G;
         when 16#23# => return Key_H;
         when 16#24# => return Key_J;
         when 16#25# => return Key_K;
         when 16#26# => return Key_L;

         --  Bottom letter row.
         when 16#2C# => return Key_Z;
         when 16#2D# => return Key_X;
         when 16#2E# => return Key_C;
         when 16#2F# => return Key_V;
         when 16#30# => return Key_B;
         when 16#31# => return Key_N;
         when 16#32# => return Key_M;

         --  Number row.
         when 16#02# => return Key_1;
         when 16#03# => return Key_2;
         when 16#04# => return Key_3;
         when 16#05# => return Key_4;
         when 16#06# => return Key_5;
         when 16#07# => return Key_6;
         when 16#08# => return Key_7;
         when 16#09# => return Key_8;
         when 16#0A# => return Key_9;
         when 16#0B# => return Key_0;

         --  Punctuation.
         when 16#0C# => return Key_Minus;
         when 16#0D# => return Key_Equals;
         when 16#1A# => return Key_Left_Bracket;
         when 16#1B# => return Key_Right_Bracket;
         when 16#2B# => return Key_Backslash;
         when 16#27# => return Key_Semicolon;
         when 16#28# => return Key_Apostrophe;
         when 16#29# => return Key_Grave;
         when 16#33# => return Key_Comma;
         when 16#34# => return Key_Period;
         when 16#35# => return Key_Slash;

         --  Common special keys.
         when 16#01# => return Key_Escape;
         when 16#0E# => return Key_Backspace;
         when 16#0F# => return Key_Tab;
         when 16#1C# => return Key_Return;
         when 16#39# => return Key_Space;
         when 16#3A# => return Key_Caps_Lock;
         when 16#46# => return Key_Scroll_Lock;

         --  Function keys.
         when 16#3B# .. 16#44# =>
            return Key'Val
              (Key'Pos (Key_F1) + Code - 16#3B#);

         when 16#57# => return Key_F11;
         when 16#58# => return Key_F12;

         --  Modifiers.
         when 16#2A#  => return Key_Left_Shift;
         when 16#36#  => return Key_Right_Shift;
         when 16#1D#  => return Key_Left_Ctrl;
         when 16#11D# => return Key_Right_Ctrl;
         when 16#38#  => return Key_Left_Alt;
         when 16#138# => return Key_Right_Alt;
         when 16#15B# => return Key_Left_Super;
         when 16#15C# => return Key_Right_Super;
         when 16#15D# => return Key_Menu;

         --  Extended navigation keys.
         when 16#147# => return Key_Home;
         when 16#148# => return Key_Up;
         when 16#149# => return Key_Page_Up;
         when 16#14B# => return Key_Left;
         when 16#14D# => return Key_Right;
         when 16#14F# => return Key_End;
         when 16#150# => return Key_Down;
         when 16#151# => return Key_Page_Down;
         when 16#152# => return Key_Insert;
         when 16#153# => return Key_Delete;

         --  Numeric keypad.
         when 16#52# => return Key_KP_0;
         when 16#4F# => return Key_KP_1;
         when 16#50# => return Key_KP_2;
         when 16#51# => return Key_KP_3;
         when 16#4B# => return Key_KP_4;
         when 16#4C# => return Key_KP_5;
         when 16#4D# => return Key_KP_6;
         when 16#47# => return Key_KP_7;
         when 16#48# => return Key_KP_8;
         when 16#49# => return Key_KP_9;

         when 16#135# => return Key_KP_Divide;
         when 16#37#  => return Key_KP_Multiply;
         when 16#4A#  => return Key_KP_Minus;
         when 16#4E#  => return Key_KP_Plus;
         when 16#11C# => return Key_KP_Enter;
         when 16#53#  => return Key_KP_Period;

         --  Additional special keys.
         when 16#137# => return Key_Print_Screen;

         when others => return Key_Unknown;

      end case;
   end To_Physical_Key;
   --  End moved Win32 key mapping.

   function To_I16 (U : Unsigned_16) return Integer_16 is
     (if U >= 16#8000# then Integer_16 (Integer (U) - 65536) else Integer_16 (U));
   function Lo (L : Native_Word) return Pixels is
     (Pixels (To_I16 (Unsigned_16 (L and 16#FFFF#))));
   function Hi (L : Native_Word) return Pixels is
     (Pixels (To_I16 (Unsigned_16 ((L / 16#10000#) and 16#FFFF#))));

   function X11_Button (Code : X11_Mask) return Mouse_Button is
     (case Code is
         when 1 => Left, when 2 => Middle, when 3 => Right,
         when 8 => Back, when 9 => Forward, when others => Left);
   function X11_Wheel_X (Code : X11_Mask) return Pixels is
     (if Code = 6 then -1 else 1);
   function X11_Wheel_Y (Code : X11_Mask) return Pixels is
     (if Code = 4 then 1 else -1);

   function Win32_Button (Msg, W : Native_Word) return Mouse_Button is
     (case Msg is
         when 16#0201# | 16#0202# => Left,
         when 16#0204# | 16#0205# => Right,
         when 16#0207# | 16#0208# => Middle,
         when others => (if (W / 16#10000#) = 1 then Back else Forward));
   function Win32_Wheel (W : Native_Word) return Pixels is
     (Pixels (Integer (To_I16 (Unsigned_16 ((W / 16#10000#) and 16#FFFF#))) / 120));
end Portal.Desktop_Input;
