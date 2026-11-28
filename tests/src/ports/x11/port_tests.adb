with AUnit.Assertions;
with AUnit.Test_Cases;
with Bedrock.Screen; use Bedrock.Screen;
with Portal.Backend; use Portal.Backend;
with Portal.Input; use Portal.Input;
with Portal.Keymap;
with Ada.Environment_Variables;
with GNAT.OS_Lib;
with Ada.Real_Time;

package body Port_Tests is

   procedure Run_X11_Command (Command : String);

   procedure Test_Physical_Keymap
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_X11_Event_Handling
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_X11_Mouse_Motion
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Unsupported_Format
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_X11_Mouse_Buttons
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_X11_Delayed_Event
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_X11_Window_Close
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Run_X11_Command (Command : String) is
      use GNAT.OS_Lib;

      Args : Argument_List (1 .. 2) :=
        [new String'("-c"), new String'(Command)];

      Status : Integer;
   begin
      Status := Spawn ("/bin/sh", Args);

      Free (Args (1));
      Free (Args (2));

      AUnit.Assertions.Assert
        (Status = 0, "Native command failed: " & Command);
   end Run_X11_Command;

   procedure Test_Physical_Keymap
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      use Portal.Keymap;
   begin
      --  Physical letter positions.
      AUnit.Assertions.Assert
        (Key_From_Name ("AD02") = Key_W, "Physical W");

      AUnit.Assertions.Assert
        (Key_From_Name ("AC02") = Key_S, "Physical S");

      AUnit.Assertions.Assert
        (Key_From_Name ("AD08") = Key_I, "Physical I");

      AUnit.Assertions.Assert
        (Key_From_Name ("AC08") = Key_K, "Physical K");

      --  Left and right modifiers.
      AUnit.Assertions.Assert
        (Key_From_Name ("LFSH") = Key_Left_Shift,
         "Left Shift");

      AUnit.Assertions.Assert
        (Key_From_Name ("RTSH") = Key_Right_Shift,
         "Right Shift");

      AUnit.Assertions.Assert
        (Key_From_Name ("LCTL") = Key_Left_Ctrl,
         "Left Ctrl");

      AUnit.Assertions.Assert
        (Key_From_Name ("RCTL") = Key_Right_Ctrl,
         "Right Ctrl");

      AUnit.Assertions.Assert
        (Key_From_Name ("LALT") = Key_Left_Alt,
         "Left Alt");

      AUnit.Assertions.Assert
        (Key_From_Name ("RALT") = Key_Right_Alt,
         "Right Alt");

      --  Special and function keys.
      AUnit.Assertions.Assert
        (Key_From_Name ("ESC ") = Key_Escape,
         "Escape");

      AUnit.Assertions.Assert
        (Key_From_Name ("FK02") = Key_F2,
         "F2");

      AUnit.Assertions.Assert
        (Key_From_Name ("RTRN") = Key_Return,
         "Return");

      AUnit.Assertions.Assert
        (Key_From_Name ("KPEN") = Key_KP_Enter,
         "Keypad Enter");

      --  Native names may contain null padding.
      AUnit.Assertions.Assert
        (Key_From_Name ("ESC" & ASCII.NUL) = Key_Escape,
         "Null-padded key name");

      --  Unsupported key.
      AUnit.Assertions.Assert
        (Key_From_Name ("ZZZZ") = Key_Unknown,
         "Unknown physical key");
   end Test_Physical_Keymap;

   procedure Test_X11_Event_Handling
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);

      OK : Boolean;
      W1 : Window_Id;
      W2 : Window_Id;
      E  : Event;

      Pressed     : Boolean := False;
      Released    : Boolean := False;
      Focus_Lost  : Boolean := False;
      State_Clear : Boolean := False;

      Input_Key : constant String :=
        (if Ada.Environment_Variables.Value
           ("PORTAL_TEST_X11_LAYOUT", "us") = "fr"
         then "z"
         else "w");

      procedure Expect_Key
        (Kind : Event_Kind; Code : Key);

      procedure Check_Modifiers
        (Actual : Modifiers;
         Shift_On, Ctrl_On, Alt_On : Boolean);

      procedure Test_Modifier
        (Native_Key : String;
         Physical_Key : Key;
         Shift_On, Ctrl_On, Alt_On : Boolean);

      procedure Expect_Key
        (Kind : Event_Kind; Code : Key)
      is
      begin
         for I in 1 .. 50 loop
            Wait (E, 20);

            if E.Kind = Kind
              and then E.Window = W2
              and then E.Key = Code
            then
               return;
            end if;
         end loop;

         AUnit.Assertions.Assert
           (False, "Expected native keyboard event missing");
      end Expect_Key;

      procedure Check_Modifiers
        (Actual : Modifiers;
         Shift_On, Ctrl_On, Alt_On : Boolean)
      is
      begin
         AUnit.Assertions.Assert
           (Actual.Shift = Shift_On,
            "Incorrect Shift modifier state");

         AUnit.Assertions.Assert
           (Actual.Ctrl = Ctrl_On,
            "Incorrect Ctrl modifier state");

         AUnit.Assertions.Assert
           (Actual.Alt = Alt_On,
            "Incorrect Alt modifier state: expected " &
            Boolean'Image (Alt_On) & ", received " &
            Boolean'Image (Actual.Alt) & ", event " &
            Event_Kind'Image (E.Kind) & ", key " &
            Key'Image (E.Key));
      end Check_Modifiers;

      procedure Test_Modifier
        (Native_Key : String;
         Physical_Key : Key;
         Shift_On, Ctrl_On, Alt_On : Boolean)
      is
      begin
         --  Press the native modifier key.
         Run_X11_Command
           ("xdotool keydown " & Native_Key);

         Expect_Key (Key_Down, Physical_Key);

         AUnit.Assertions.Assert
           (Is_Key_Down (Physical_Key),
            "Modifier key state not set");

         Check_Modifiers
           (Current_Modifiers,
            Shift_On, Ctrl_On, Alt_On);

         --  Generate keyboard events while the modifier is held.
         Run_X11_Command ("xdotool key F2");

         Expect_Key (Key_Down, Key_F2);

         Check_Modifiers
           (E.Mods, Shift_On, Ctrl_On, Alt_On);

         Expect_Key (Key_Up, Key_F2);

         Check_Modifiers
           (E.Mods, Shift_On, Ctrl_On, Alt_On);

         --  Release the modifier.
         Run_X11_Command
           ("xdotool keyup " & Native_Key);

         Expect_Key (Key_Up, Physical_Key);

         AUnit.Assertions.Assert
           (not Is_Key_Down (Physical_Key),
            "Modifier key state not cleared");

         Check_Modifiers
           (Current_Modifiers, False, False, False);

         --  Subsequent events must not contain stale modifiers.
         Run_X11_Command ("xdotool key F2");

         Expect_Key (Key_Down, Key_F2);

         Check_Modifiers
           (E.Mods, False, False, False);

         Expect_Key (Key_Up, Key_F2);

         Check_Modifiers
           (E.Mods, False, False, False);
      end Test_Modifier;
   begin
      Initialize (OK);
      AUnit.Assertions.Assert (OK, "Initialization failed");

      Create_Window
        ("PAL Queue A", (320, 240),
         (Hidden => False, others => <>), W1);

      Create_Window
        ("PAL Queue B", (320, 240),
         (Hidden => False, others => <>), W2);

      AUnit.Assertions.Assert
        (W1 /= No_Window and then W2 /= No_Window,
         "Window creation failed");

      --  Give the first window keyboard focus.
      Run_X11_Command
        ("xdotool search --sync --onlyvisible " &
         "--name '^PAL Queue A$' windowfocus --sync");

      --  Drain initial native window events.
      loop
         Poll (E);
         exit when E.Kind = None;
      end loop;

      --  Fill the application event queue.
      for I in 1 .. 256 loop
         Push ((Kind => Quit, Time => Ticks (I),
                Window => No_Window));
      end loop;

      --  Generate native keyboard events while the queue is full.
      Run_X11_Command ("xdotool key " & Input_Key);

      Sleep (50);

      --  Verify that existing events retain their order.
      for I in 1 .. 256 loop
         Poll (E);

         AUnit.Assertions.Assert
           (E.Kind = Quit and then E.Time = Ticks (I),
            "Queued event was lost or reordered");
      end loop;

      --  Verify that native keyboard events were preserved.
      for I in 1 .. 50 loop
         Wait (E, 20);

         if E.Kind = Key_Down
           and then E.Window = W1
           and then E.Key = Key_W
         then
            Pressed := True;
         elsif E.Kind = Key_Up
           and then E.Window = W1
           and then E.Key = Key_W
         then
            Released := Pressed;
            exit;
         end if;
      end loop;

      AUnit.Assertions.Assert
        (Pressed and Released,
         "Native keyboard events lost during queue saturation");

      --  Hold the physical W key and verify keyboard state.
      Run_X11_Command ("xdotool keydown " & Input_Key);

      Pressed := False;

      for I in 1 .. 50 loop
         Wait (E, 20);

         if E.Kind = Key_Down
           and then E.Window = W1
           and then E.Key = Key_W
         then
            Pressed := Is_Key_Down (Key_W);
            exit;
         end if;
      end loop;

      --  Transfer focus while W remains held.
      Run_X11_Command
        ("xdotool search --sync --onlyvisible " &
         "--name '^PAL Queue B$' windowfocus --sync");

      for I in 1 .. 50 loop
         Wait (E, 20);

         if E.Kind = Window_Focus_Out
           and then E.Window = W1
         then
            Focus_Lost := True;
            State_Clear := not Is_Key_Down (Key_W);
            exit;
         end if;
      end loop;

      --  Release the native key before evaluating assertions.
      Run_X11_Command ("xdotool keyup " & Input_Key);

      AUnit.Assertions.Assert
        (Pressed, "Keyboard state was not updated");

      AUnit.Assertions.Assert
        (Focus_Lost, "Focus loss event was not received");

      AUnit.Assertions.Assert
        (State_Clear, "Keyboard state retained after focus loss");

      --  Ensure the second window has keyboard focus.
      Run_X11_Command
        ("xdotool search --sync --onlyvisible " &
         "--name '^PAL Queue B$' windowfocus --sync");

      --  Drain events remaining from the focus test.
      loop
         Poll (E);
         exit when E.Kind = None;
      end loop;

      --  Verify native Shift handling.
      Test_Modifier
        ("Shift_L", Key_Left_Shift,
         Shift_On => True,
         Ctrl_On  => False,
         Alt_On   => False);

      --  Verify native Ctrl handling.
      Test_Modifier
        ("Control_L", Key_Left_Ctrl,
         Shift_On => False,
         Ctrl_On  => True,
         Alt_On   => False);

      --  Verify native Alt handling.
      Test_Modifier
        ("Alt_L", Key_Left_Alt,
         Shift_On => False,
         Ctrl_On  => False,
         Alt_On   => True);

      Finalize;

   exception
      when others =>
         --  Release any keys left held by a failed test.
         begin
            Run_X11_Command
              ("xdotool keyup " & Input_Key &
               " Shift_L Control_L Alt_L F2");
         exception
            when others =>
               null;
         end;

         if Is_Initialized then
            Finalize;
         end if;

         raise;
   end Test_X11_Event_Handling;

   procedure Test_X11_Mouse_Motion
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);

      OK : Boolean;
      W  : Window_Id;
      E  : Event;

      procedure Expect_Move (X, Y, DX, DY : Pixels);

      procedure Expect_Move (X, Y, DX, DY : Pixels) is
      begin
         for I in 1 .. 50 loop
            Wait (E, 20);

            if E.Kind = Mouse_Move
              and then E.Window = W
              and then E.At_Pos = (X, Y)
            then
               AUnit.Assertions.Assert
                 (E.Delta_X = DX, "Incorrect horizontal delta");

               AUnit.Assertions.Assert
                 (E.Delta_Y = DY, "Incorrect vertical delta");

               return;
            end if;
         end loop;

         AUnit.Assertions.Assert
           (False, "Expected mouse movement was not received");
      end Expect_Move;

   begin
      Initialize (OK);

      AUnit.Assertions.Assert
        (OK, "Initialization failed");

      Create_Window
        ("PAL Mouse Test", (320, 240),
         (Hidden => False, others => <>), W);

      AUnit.Assertions.Assert
        (W /= No_Window, "Window creation failed");

      Run_X11_Command
        ("xdotool search --sync --onlyvisible " &
         "--name '^PAL Mouse Test$' windowfocus --sync");

      --  Start with the pointer outside the window.
      Run_X11_Command ("xdotool mousemove 600 600");

      loop
         Poll (E);
         exit when E.Kind = None;
      end loop;

      --  First movement establishes the baseline.
      Run_X11_Command
        ("xdotool mousemove --window " &
         "$(xdotool search --name '^PAL Mouse Test$') 40 50");

      Expect_Move (40, 50, 0, 0);

      --  Positive movement.
      Run_X11_Command
        ("xdotool mousemove --window " &
         "$(xdotool search --name '^PAL Mouse Test$') 100 80");

      Expect_Move (100, 80, 60, 30);

      --  Negative movement.
      Run_X11_Command
        ("xdotool mousemove --window " &
         "$(xdotool search --name '^PAL Mouse Test$') 70 60");

      Expect_Move (70, 60, -30, -20);

      --  Leave the window and drain pending events.
      Run_X11_Command ("xdotool mousemove 600 600");

      loop
         Poll (E);
         exit when E.Kind = None;
      end loop;

      --  Reenter the window: the baseline must reset.
      Run_X11_Command
        ("xdotool mousemove --window " &
         "$(xdotool search --name '^PAL Mouse Test$') 150 120");

      Expect_Move (150, 120, 0, 0);

      Finalize;

   exception
      when others =>
         if Is_Initialized then
            Finalize;
         end if;

         raise;
   end Test_X11_Mouse_Motion;

   procedure Test_Unsupported_Format
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);

      OK : Boolean;
   begin
      Initialize (OK);

      AUnit.Assertions.Assert
        (not OK, "Unsupported pixel format was accepted");

      AUnit.Assertions.Assert
        (not Is_Initialized,
         "Backend initialized with unsupported pixel format");

   exception
      when others =>
         if Is_Initialized then
            Finalize;
         end if;

         raise;
   end Test_Unsupported_Format;

   procedure Test_X11_Mouse_Buttons
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      OK : Boolean;
      W  : Window_Id;
      E  : Event;
      Expected : Button_State := [others => False];

      procedure Expect_Button
        (Kind : Event_Kind; Button : Mouse_Button; Down : Boolean);

      procedure Expect_Button
        (Kind : Event_Kind; Button : Mouse_Button; Down : Boolean)
      is
      begin
         for I in 1 .. 50 loop
            Wait (E, 20);
            if E.Kind in Mouse_Down | Mouse_Up then
               AUnit.Assertions.Assert
                 (E.Kind = Kind and then E.Window = W
                  and then E.Button = Button and then E.Where = (80, 60),
                  "Incorrect native button event");
               Expected (Button) := Down;
               AUnit.Assertions.Assert
                 (Mouse_Buttons = Expected, "Incorrect polled button state");
               return;
            end if;
         end loop;
         AUnit.Assertions.Assert (False, "Native button event missing");
      end Expect_Button;
   begin
      Initialize (OK);
      AUnit.Assertions.Assert (OK, "Initialization failed");
      Create_Window
        ("PAL Button Test", (320, 240),
         (Hidden => False, others => <>), W);
      AUnit.Assertions.Assert (W /= No_Window, "Creation failed");
      Run_X11_Command
        ("xdotool search --sync --onlyvisible " &
         "--name '^PAL Button Test$' windowfocus --sync");
      Run_X11_Command
        ("xdotool mousemove --window " &
         "$(xdotool search --name '^PAL Button Test$') 80 60");
      Sleep (50);
      loop
         Poll (E);
         exit when E.Kind = None;
      end loop;
      AUnit.Assertions.Assert (Mouse_Buttons = Expected, "Initial buttons");

      for Button in Mouse_Button range Left .. Right loop
         declare
            Number : constant Positive := Mouse_Button'Pos (Button) + 1;
         begin
            Run_X11_Command ("xdotool mousedown" & Positive'Image (Number));
            Expect_Button (Mouse_Down, Button, True);
            Run_X11_Command ("xdotool mouseup" & Positive'Image (Number));
            Expect_Button (Mouse_Up, Button, False);
         end;
      end loop;

      Run_X11_Command ("xdotool mousedown 1");
      Expect_Button (Mouse_Down, Left, True);
      Run_X11_Command ("xdotool mousedown 3");
      Expect_Button (Mouse_Down, Right, True);
      Run_X11_Command ("xdotool mouseup 1");
      Expect_Button (Mouse_Up, Left, False);
      Run_X11_Command ("xdotool mouseup 3");
      Expect_Button (Mouse_Up, Right, False);
      Destroy_Window (W);
      Finalize;
   exception
      when others =>
         begin
            Run_X11_Command ("xdotool mouseup 1 mouseup 2 mouseup 3");
         exception
            when others =>
               null;
         end;
         if Is_Initialized then
            Finalize;
         end if;
         raise;
   end Test_X11_Mouse_Buttons;

   procedure Test_X11_Delayed_Event
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      use Ada.Real_Time;
      OK      : Boolean;
      W       : Window_Id;
      E       : Event;
      Started : Ada.Real_Time.Time;
      Elapsed : Duration;
   begin
      Initialize (OK);
      AUnit.Assertions.Assert (OK, "Initialization failed");
      Create_Window
        ("PAL Wait Test", (320, 240),
         (Hidden => False, others => <>), W);
      AUnit.Assertions.Assert (W /= No_Window, "Creation failed");
      Run_X11_Command
        ("xdotool search --sync --onlyvisible " &
         "--name '^PAL Wait Test$' windowfocus --sync");
      Sleep (50);
      loop
         Poll (E);
         exit when E.Kind = None;
      end loop;

      --  Generate native input while the backend is waiting.
      Run_X11_Command
        ("xdotool sleep 0.25 key F2 </dev/null >/dev/null 2>&1 &");
      Started := Clock;
      loop
         Wait (E, 1500);
         Elapsed := To_Duration (Clock - Started);
         exit when E.Kind = None or else Elapsed >= 1.5
           or else (E.Kind = Key_Down and then E.Key = Key_F2
                    and then E.Window = W);
      end loop;
      AUnit.Assertions.Assert
        (E.Kind = Key_Down and then E.Key = Key_F2 and then E.Window = W,
         "Delayed native key event not received");
      AUnit.Assertions.Assert
        (Elapsed in 0.03 .. 1.5, "Delayed event did not arrive during wait");

      --  Consume the release before terminating the test.
      for I in 1 .. 50 loop
         Wait (E, 20);

         exit when E.Kind = Key_Up
           and then E.Key = Key_F2
           and then E.Window = W;
      end loop;

      AUnit.Assertions.Assert
        (E.Kind = Key_Up
         and then E.Key = Key_F2
         and then E.Window = W,
         "Delayed native key release not received");

      Destroy_Window (W);
      Finalize;
   exception
      when others =>
         if Is_Initialized then
            Finalize;
         end if;
         raise;
   end Test_X11_Delayed_Event;

   procedure Test_X11_Window_Close
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);

      OK : Boolean;
      W1 : Window_Id;
      W2 : Window_Id;
      E  : Event;

      Received : Boolean := False;
   begin
      Initialize (OK);

      AUnit.Assertions.Assert
        (OK, "Initialization failed");

      Create_Window
        ("PAL Close Test", (320, 240),
         (Hidden => False, others => <>), W1);

      Create_Window
        ("PAL Other Window", (320, 240),
         (Hidden => True, others => <>), W2);

      AUnit.Assertions.Assert
        (W1 /= No_Window and then W2 /= No_Window,
         "Window creation failed");

      --  Wait until the target window is visible and send
      --  a native WM_DELETE_WINDOW client message.
      Run_X11_Command
        ("id=$(xdotool search --sync --onlyvisible " &
         "--name '^PAL Close Test$') && " &
         "python3 src/ports/x11/send_close.py ""$id""");

      --  Wait for the translated close event.
      for I in 1 .. 50 loop
         Wait (E, 20);

         if E.Kind = Window_Close then
            AUnit.Assertions.Assert
              (E.Window = W1,
               "Close event identifies incorrect window");

            Received := True;
            exit;
         end if;
      end loop;

      AUnit.Assertions.Assert
        (Received,
         "Native window close event was not received");

      --  A close request must not implicitly destroy a window.
      AUnit.Assertions.Assert
        (Is_Open (W1),
         "Window destroyed before application requested it");

      AUnit.Assertions.Assert
        (Is_Open (W2),
         "Unrelated window affected by close request");

      --  The application explicitly destroys the target.
      Destroy_Window (W1);

      AUnit.Assertions.Assert
        (not Is_Open (W1),
         "Requested window destruction failed");

      AUnit.Assertions.Assert
        (Is_Open (W2),
         "Unrelated window destroyed");

      Destroy_Window (W2);

      Finalize;

   exception
      when others =>
         if Is_Initialized then
            Finalize;
         end if;

         raise;
   end Test_X11_Window_Close;

   procedure Register
     (T : in out Base_Tests.Base_Test; Selection : String)
   is
   begin
      if Selection = "unsupported-format" then
         AUnit.Test_Cases.Registration.Register_Routine
           (T, Test_Unsupported_Format'Access, "IT-FB-02: Unsupported Pixel Format");
         return;
      end if;

      if Selection = "all" or else Selection = "unit" then
         AUnit.Test_Cases.Registration.Register_Routine
           (T, Test_Physical_Keymap'Access, "UT-X11: Physical Keymap");
      end if;

      if (Selection = "all" or else Selection = "integration")
        and then Ada.Environment_Variables.Value
          ("PORTAL_TEST_X11_INPUT", "") = "1"
      then
         AUnit.Test_Cases.Registration.Register_Routine
           (T, Test_X11_Event_Handling'Access, "IT-X11: Native Event Handling");
         AUnit.Test_Cases.Registration.Register_Routine
           (T, Test_X11_Mouse_Motion'Access, "IT-X11: Mouse Motion");
         AUnit.Test_Cases.Registration.Register_Routine
           (T, Test_X11_Mouse_Buttons'Access, "IT-X11: Mouse Buttons");
         AUnit.Test_Cases.Registration.Register_Routine
           (T, Test_X11_Delayed_Event'Access, "IT-X11: Delayed Event");
         AUnit.Test_Cases.Registration.Register_Routine
           (T, Test_X11_Window_Close'Access, "IT-X11: Window Close");
      end if;
   end Register;

end Port_Tests;
