with AUnit.Assertions; use AUnit.Assertions;
with AUnit.Test_Cases;
with Bedrock.Screen; use Bedrock.Screen;
with Portal.Input; use Portal.Input;
with Portal.Dpi_Math; use Portal.Dpi_Math;
with Portal.Desktop_Input; use Portal.Desktop_Input;
with Portal.Local_Clipboard; use Portal.Local_Clipboard;

package body Remaining_Component_Tests is
   procedure Test_DPI_Conversion
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_DPI_Fallback
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Modifier_Mapping
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Win32_Keys
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Win32_Coordinates
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Button_And_Wheel_Mapping
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Clipboard_Storage
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Clipboard_Truncation
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Clipboard_Empty_Reset
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_DPI_Conversion
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (X11_Scale (96.0) = 100 and Win32_Scale (96) = 100, "Base DPI");
      Assert (X11_Scale (144.0) = 150 and Win32_Scale (144) = 150, "150 percent");
      Assert (X11_Scale (192.0) = 200 and Win32_Scale (192) = 200, "200 percent");
      Assert (X11_Scale (97.0) = 101 and Win32_Scale (97) = 101, "Rounding");
      Assert (X11_Scale (98.5) = 103, "X11 fractional DPI rounding");
   end Test_DPI_Conversion;

   procedure Test_DPI_Fallback
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (X11_Scale (48.0) = 50 and X11_Scale (768.0) = 800, "X11 bounds");
      Assert (X11_Scale (47.0) = 100 and X11_Scale (769.0) = 100, "X11 fallback");
      Assert (X11_Scale (0.0) = 100 and Win32_Scale (0) = 100, "Zero fallback");
      Assert (Win32_Scale (1) = 1, "Minimum positive Win32 scale");
   end Test_DPI_Fallback;

   procedure Test_Modifier_Mapping
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      K : Key_State := [others => False];
   begin
      Assert (X11_Modifiers (0) = No_Modifiers, "Empty X11 modifiers");
      Assert (X11_Modifiers (1) = (Shift => True, others => False), "Shift mask");
      Assert (X11_Modifiers (2) = (Caps_Lock => True, others => False), "Caps mask");
      Assert (X11_Modifiers (4) = (Ctrl => True, others => False), "Ctrl mask");
      Assert (X11_Modifiers (8) = (Alt => True, others => False), "Alt mask");
      Assert (X11_Modifiers (64) = (Super => True, others => False), "Super mask");
      Assert (X11_Modifiers (79) = (others => True), "Combined masks");
      Assert (Win32_Modifiers (K) = No_Modifiers, "Empty Win32 modifiers");
      K (Key_Right_Shift) := True;
      K (Key_Left_Ctrl) := True;
      K (Key_Right_Alt) := True;
      K (Key_Left_Super) := True;
      K (Key_Caps_Lock) := True;
      Assert (Win32_Modifiers (K) = (others => True), "Tracked modifiers");
      K (Key_Right_Shift) := False;
      Assert (not Win32_Modifiers (K).Shift, "Modifier cleared");
   end Test_Modifier_Mapping;

   procedure Test_Win32_Keys
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (To_Physical_Key (16#5A#, 16#00110000#) = Key_W, "Physical W");
      Assert (To_Physical_Key (16#41#, 16#001E0000#) = Key_A, "Physical A");
      Assert (To_Physical_Key (0, 16#001D0000#) = Key_Left_Ctrl, "Left Ctrl");
      Assert (To_Physical_Key (0, 16#011D0000#) = Key_Right_Ctrl, "Extended Ctrl");
      Assert (To_Physical_Key (0, 16#01480000#) = Key_Up, "Extended navigation");
      Assert (To_Physical_Key (0, 16#00480000#) = Key_KP_8, "Keypad distinction");
      Assert (To_Physical_Key (16#41#, 0) = Key_A, "Zero scancode fallback");
      Assert (To_Physical_Key (16#41#, 16#00FF0000#) = Key_Unknown,
              "Unknown nonzero scancode");
      Assert (To_Physical_Key (16#13#, 0) = Key_Pause, "Pause");
      Assert (To_Physical_Key (16#2C#, 0) = Key_Print_Screen, "Print screen");
   end Test_Win32_Keys;

   procedure Test_Win32_Coordinates
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (Lo (16#00020001#) = 1 and Hi (16#00020001#) = 2, "Positive halves");
      Assert (Lo (16#FFFEFFFF#) = -1 and Hi (16#FFFEFFFF#) = -2, "Negative halves");
      Assert (Lo (16#7FFF8000#) = Pixels'First
              and Hi (16#7FFF8000#) = Pixels'Last, "Coordinate limits");
   end Test_Win32_Coordinates;

   procedure Test_Button_And_Wheel_Mapping
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (X11_Button (1) = Left and X11_Button (2) = Middle
              and X11_Button (3) = Right, "X11 primary buttons");
      Assert (X11_Button (8) = Back and X11_Button (9) = Forward, "X11 extra buttons");
      Assert (X11_Wheel_Y (4) = 1 and X11_Wheel_Y (5) = -1, "X11 vertical");
      Assert (X11_Wheel_X (6) = -1 and X11_Wheel_X (7) = 1, "X11 horizontal");
      Assert (Win32_Button (16#0201#, 0) = Left
              and Win32_Button (16#0202#, 0) = Left, "Win32 left");
      Assert (Win32_Button (16#0204#, 0) = Right
              and Win32_Button (16#0205#, 0) = Right, "Win32 right");
      Assert (Win32_Button (16#0207#, 0) = Middle
              and Win32_Button (16#0208#, 0) = Middle, "Win32 middle");
      Assert (Win32_Button (16#020B#, 16#00010000#) = Back
              and Win32_Button (16#020C#, 16#00020000#) = Forward, "Win32 extras");
      Assert (Win32_Wheel (16#00780000#) = 1, "Win32 positive scroll");
      Assert (Win32_Wheel (16#FF880000#) = -1, "Win32 negative scroll");
   end Test_Button_And_Wheel_Mapping;

   procedure Test_Clipboard_Storage
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      C : Storage (64 * 1024);
      Payload : constant String (1 .. C.Capacity) := [others => 'q'];
      Text : String (1 .. C.Capacity);
      UTF8 : constant String := Character'Val (16#C3#) & Character'Val (16#A9#);
      Last : Natural;
   begin
      Put (C, UTF8);
      Read (C, Text, Last);
      Assert (Last = 2 and then Text (1 .. Last) = UTF8, "UTF8 byte storage");
      Put (C, Payload);
      Read (C, Text, Last);
      Assert (Last = C.Capacity and then Text = Payload, "Maximum capacity");
      Put (C, "x");
      Read (C, Text, Last);
      Assert (Last = 1 and then Text (1) = 'x', "Replacement");
   end Test_Clipboard_Storage;

   procedure Test_Clipboard_Truncation
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      C : Storage (64);
      Text : String (8 .. 9);
      Last : Natural;
   begin
      Put (C, "hello");
      Read (C, Text, Last);
      Assert (Text = "he" and Last = 9, "Truncated nonstandard bounds");
      Put (C, "x");
      Read (C, Text, Last);
      Assert (Last = 8 and Text (8) = 'x', "Short read index");
   end Test_Clipboard_Truncation;

   procedure Test_Clipboard_Empty_Reset
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      C : Storage (64);
      Text : String (5 .. 8);
      Empty : String (7 .. 6);
      Last : Natural;
   begin
      Read (C, Text, Last);
      Assert (Last = 4, "Initially empty");
      Put (C, "abc");
      Read (C, Empty, Last);
      Assert (Last = 6, "Empty output buffer");
      Reset (C);
      Read (C, Text, Last);
      Assert (Last = 4, "Reset");
      Put (C, "x");
      Put (C, "");
      Read (C, Text, Last);
      Assert (Last = 4, "Empty replacement");
   end Test_Clipboard_Empty_Reset;

   procedure Register (T : in out Base_Tests.Base_Test) is
   begin
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_DPI_Conversion'Access, "UT-033: DPI Conversion");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_DPI_Fallback'Access, "UT-034: DPI Fallback");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Modifier_Mapping'Access, "UT-040: Modifier Mapping");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Win32_Keys'Access, "UT-041: Win32 Keys");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Win32_Coordinates'Access, "UT-042: Win32 Coordinates");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Button_And_Wheel_Mapping'Access, "UT-043: Button And Wheel Mapping");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Clipboard_Storage'Access, "UT-044: Clipboard Storage");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Clipboard_Truncation'Access, "UT-045: Clipboard Truncation");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Clipboard_Empty_Reset'Access, "UT-046: Clipboard Empty Reset");
   end Register;
end Remaining_Component_Tests;
