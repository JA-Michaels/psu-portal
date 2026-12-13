with AUnit.Assertions; use AUnit.Assertions;
with AUnit.Test_Cases;
with Ada.Environment_Variables;
with GNAT.OS_Lib;
with Bedrock.Screen; use Bedrock.Screen;
with Portal.Backend; use Portal.Backend;
with Portal.Input; use Portal.Input;
with Portal.Framebuffer; use Portal.Framebuffer;

package body Additional_X11_Tests is
   procedure Test_Native_Pixels
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Native_Scale
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Unavailable_Display
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Native_Window_Properties
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Native_Scroll
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Native_Text_Input
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Run_Command (Command : String);

   procedure Run_Command (Command : String) is
      use GNAT.OS_Lib;
      Args : Argument_List (1 .. 2) :=
        [new String'("-c"), new String'(Command)];
      Status : Integer;
   begin
      Status := Spawn ("/bin/sh", Args);
      Free (Args (1));
      Free (Args (2));
      Assert (Status = 0, "Native command failed: " & Command);
   end Run_Command;

   procedure Test_Native_Pixels
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      OK : Boolean;
      W : Window_Id;
      F : Buffer (59, 79);
      Small : Buffer (19, 29);
      Large : Buffer (79, 99);
      Title : constant String := "PAL Pixel Readback";
   begin
      Initialize (OK);
      Assert (OK, "Initialize");
      Create_Window (Title, (80, 60), (others => <>), W);
      Assert (W /= No_Window, "Create");
      Run_Command ("timeout 5s xdotool search --sync --onlyvisible " &
                   "--name '^PAL Pixel Readback$' >/dev/null");
      Clear (F, (0, 0, 255, 255));
      Fill (F, ((0, 0), (40, 30)), (255, 0, 0, 255));
      Fill (F, ((40, 30), (40, 30)), (0, 255, 0, 255));
      Present (W, F);
      Run_Command ("python3 src/ports/x11/check_pixels.py 'PAL Pixel Readback' " &
                   "0,0,ff0000 79,0,0000ff 0,59,0000ff 79,59,00ff00");
      Clear (Small, (255, 255, 0, 255));
      Present (W, Small);
      Run_Command ("python3 src/ports/x11/check_pixels.py 'PAL Pixel Readback' " &
                   "0,0,ffff00 29,19,ffff00 30,19,ff0000 79,59,00ff00");
      Clear (Large, (255, 0, 255, 255));
      Fill (Large, ((40, 30), (60, 50)), (0, 255, 255, 255));
      Present (W, Large);
      Run_Command ("python3 src/ports/x11/check_pixels.py 'PAL Pixel Readback' " &
                   "0,0,ff00ff 79,0,ff00ff 0,59,ff00ff 79,59,00ffff");
      Destroy_Window (W);
      Finalize;
   exception
      when others =>
         if Is_Initialized then
            Finalize;
         end if;
         raise;
   end Test_Native_Pixels;

   procedure Test_Native_Scale
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      OK : Boolean;
      W : Window_Id;
      Expected : constant Positive := Positive'Value
        (Ada.Environment_Variables.Value ("PORTAL_TEST_X11_SCALE", "100"));
   begin
      Initialize (OK);
      Assert (OK, "Initialize");
      Create_Window ("PAL Scale Test", (40, 40), (Hidden => True, others => <>), W);
      Assert (W /= No_Window, "Create");
      Assert (Scale (W) = Expected, "Scale does not match Xft.dpi fixture");
      Destroy_Window (W);
      Finalize;
   exception
      when others =>
         if Is_Initialized then
            Finalize;
         end if;
         raise;
   end Test_Native_Scale;

   procedure Test_Unavailable_Display
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      use Ada.Environment_Variables;
      Saved : constant String := Value ("DISPLAY");
      OK : Boolean;
   begin
      Set ("DISPLAY", "invalid-display");
      Initialize (OK);
      Set ("DISPLAY", Saved);
      Assert (not OK and not Is_Initialized, "Unavailable display must fail");
   exception
      when others =>
         Set ("DISPLAY", Saved);
         if Is_Initialized then
            Finalize;
         end if;
         raise;
   end Test_Unavailable_Display;

   procedure Test_Native_Window_Properties
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      OK : Boolean;
      W : Window_Id;
   begin
      Initialize (OK);
      Assert (OK, "Initialize");
      Create_Window ("PAL Hidden Property", (80, 60), (Hidden => True, others => <>), W);
      Assert (W /= No_Window and then Get_Size (W) = (80, 60), "Create dimensions");
      Run_Command ("xdotool search --name '^PAL Hidden Property$' >/dev/null && " &
                   "! xdotool search --onlyvisible --name '^PAL Hidden Property$'");
      Set_Title (W, "PAL Visible Property");
      Show (W);
      Run_Command ("timeout 5s xdotool search --sync --onlyvisible " &
                   "--name '^PAL Visible Property$' >/dev/null");
      --  Observe cursor behavior using XFixes on the private Xvfb display.
      Run_Command ("id=$(xdotool search --onlyvisible " &
                   "--name '^PAL Visible Property$') && " &
                   "xdotool mousemove --window $id 10 10");
      Set_Cursor (W, Arrow);
      Run_Command ("python3 src/ports/x11/check_cursor.py capture");
      Set_Cursor (W, Crosshair);
      Run_Command ("python3 src/ports/x11/check_cursor.py different");
      Set_Cursor_Visible (False);
      Run_Command ("python3 src/ports/x11/check_cursor.py hidden");
      Set_Cursor_Visible (True);
      Run_Command ("python3 src/ports/x11/check_cursor.py different");
      Hide (W);
      Run_Command ("sleep 0.1; ! xdotool search --onlyvisible " &
                   "--name '^PAL Visible Property$'");
      Destroy_Window (W);
      Finalize;
   exception
      when others =>
         if Is_Initialized then
            Finalize;
         end if;
         raise;
   end Test_Native_Window_Properties;

   procedure Test_Native_Scroll
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      OK : Boolean;
      W : Window_Id;
      E : Event;
      Found : Boolean;
      Expected_X, Expected_Y : Integer;
   begin
      Initialize (OK);
      Assert (OK, "Initialize");
      Create_Window ("PAL Scroll Test", (200, 160), (others => <>), W);
      Assert (W /= No_Window, "Create");
      Run_Command ("id=$(timeout 5s xdotool search --sync --onlyvisible " &
                   "--name '^PAL Scroll Test$') && " &
                   "xdotool mousemove --window $id 40 50");
      for B in 4 .. 7 loop
         Expected_X := (case B is when 6 => -1, when 7 => 1, when others => 0);
         Expected_Y := (case B is when 4 => 1, when 5 => -1, when others => 0);
         Run_Command ("xdotool click" & Integer'Image (B));
         Found := False;
         for I in 1 .. 50 loop
            Wait (E, 20);
            if E.Kind = Mouse_Wheel and then E.Window = W then
               Assert (Integer (E.Wheel_X) = Expected_X and
                       Integer (E.Wheel_Y) = Expected_Y, "Scroll direction");
               Found := True;
               exit;
            end if;
         end loop;
         Assert (Found, "Native scroll missing");
      end loop;
      Assert (Mouse_Position (W) = (40, 50), "Pointer position query");
      Destroy_Window (W);
      Finalize;
   exception
      when others =>
         if Is_Initialized then
            Finalize;
         end if;
         raise;
   end Test_Native_Scroll;

   procedure Test_Native_Text_Input
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      OK : Boolean;
      W : Window_Id;
      E : Event;
      Saw_Text, Saw_Key, Saw_Release : Boolean;
   begin
      Initialize (OK);
      Assert (OK, "Initialize");
      Create_Window ("PAL Text Test", (200, 160), (others => <>), W);
      Assert (W /= No_Window, "Create");
      Run_Command ("id=$(timeout 5s xdotool search --sync --onlyvisible " &
                   "--name '^PAL Text Test$') && xdotool windowfocus --sync $id");
      for Enabled in Boolean loop
         Set_Text_Input (W, Enabled);
         Saw_Text := False;
         Saw_Key := False;
         Saw_Release := False;
         Run_Command ("xdotool key a");
         for I in 1 .. 50 loop
            Wait (E, 20);
            if E.Window = W then
               case E.Kind is
                  when Text_Input =>
                     Assert (E.Length = 1 and then E.Text (1) = 'a', "ASCII payload");
                     Saw_Text := True;
                  when Key_Down => Saw_Key := True;
                  when Key_Up => Saw_Release := True;
                  when others => null;
               end case;
            end if;
            exit when Saw_Release;
         end loop;
         Assert (Saw_Key and Saw_Release, "Keyboard events preserved");
         Assert (Saw_Text = Enabled, "Text input enable/disable");
      end loop;
      Destroy_Window (W);
      Finalize;
   exception
      when others =>
         if Is_Initialized then
            Finalize;
         end if;
         raise;
   end Test_Native_Text_Input;

   procedure Register (T : in out Base_Tests.Base_Test) is
   begin
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Native_Pixels'Access, "IT-016: Native Pixels");
      if Ada.Environment_Variables.Exists ("PORTAL_TEST_X11_SCALE") then
         AUnit.Test_Cases.Registration.Register_Routine
           (T, Test_Native_Scale'Access, "IT-017: Native Scale");
      end if;
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Unavailable_Display'Access, "IT-018: Unavailable Display");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Native_Window_Properties'Access, "IT-019: Native Window Properties");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Native_Scroll'Access, "IT-020: Native Scroll");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Native_Text_Input'Access, "IT-021: Native Text Input");
   end Register;
end Additional_X11_Tests;
