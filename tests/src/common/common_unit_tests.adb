with AUnit.Assertions;
with AUnit.Test_Cases;
with Bedrock.Screen; use Bedrock.Screen;
with Bedrock.Colors; use Bedrock.Colors;
with Portal.Framebuffer; use Portal.Framebuffer;
with Portal.Input; use Portal.Input;

package body Common_Unit_Tests is

   procedure Test_Types (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Blend (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Framebuffer (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Events
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Types (T : in out AUnit.Test_Cases.Test_Case'Class) is
      --  This only needs done if the test case is not used
      pragma Unreferenced (T);
   begin
      AUnit.Assertions.Assert (Color'Size = 32, "Color is 32 bits");
      AUnit.Assertions.Assert (Modifiers'Size = 8, "Modifiers is 8 bits");
      AUnit.Assertions.Assert (Pixels'Size = 16, "Pixels is 16 bits");
   end Test_Types;

   procedure Test_Blend (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      Red   : constant Color := (255, 0, 0, 255);
      Half  : constant Color := (255, 0, 0, 128);
      Clear : constant Color := (255, 0, 0, 0);
      Blue  : constant Color := (0, 0, 255, 255);
      M     : constant Color := Blend (Half, Blue);
   begin
      AUnit.Assertions.Assert (Blend (Red, Blue) = Red, "opaque over: src");
      AUnit.Assertions.Assert (
         Blend (Clear, Blue) = Blue, "transparent over: dst");
      AUnit.Assertions.Assert (M.R in 127 .. 129, "half over: mixed R");
      AUnit.Assertions.Assert (M.B in 126 .. 128, "half over: mixed B");
      AUnit.Assertions.Assert (M.A = 255, "half over: alpha 255");
   end Test_Blend;

   procedure Test_Framebuffer (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      B  : Buffer (9, 19);   --  20 x 10
      X0, Y0, X1, Y1 : Extent;
      Empty : Boolean;
   begin
      AUnit.Assertions.Assert (Width (B) = 20, "Width");
      AUnit.Assertions.Assert (Height (B) = 10, "Height");
      AUnit.Assertions.Assert (In_Bounds (B, (19, 9)), "In_Bounds corner");
      AUnit.Assertions.Assert (not In_Bounds (B, (20, 9)), "not In_Bounds");

      Clear (B, Black);
      AUnit.Assertions.Assert (
         Get (B, (5, 5)) = Black and Get (B, (19, 9)) = Black, "Clear");

      Put (B, (3, 4), White);
      AUnit.Assertions.Assert (Get (B, (3, 4)) = White, "Put/Get");

      Clip (B, ((-5, -5), (10, 10)), X0, Y0, X1, Y1, Empty);
      AUnit.Assertions.Assert (
         not Empty and X0 = 0 and Y0 = 0 and X1 = 4 and Y1 = 4,
         "Clip top-left overhang");
      Clip (B, ((15, 5), (100, 100)), X0, Y0, X1, Y1, Empty);
      AUnit.Assertions.Assert (
         not Empty and X0 = 15 and Y0 = 5 and X1 = 19 and Y1 = 9,
         "Clip bottom-right overhang");
      Clip (B, ((30, 30), (5, 5)), X0, Y0, X1, Y1, Empty);
      AUnit.Assertions.Assert (Empty, "Clip fully outside");
      Clip (B, ((2, 2), (0, 5)), X0, Y0, X1, Y1, Empty);
      AUnit.Assertions.Assert (Empty, "Clip zero width");

      Clear (B, Black);
      Fill (B, ((2, 2), (3, 3)), White);
      AUnit.Assertions.Assert (
         Get (B, (2, 2)) = White and Get (B, (4, 4)) = White, "Fill inside");
      AUnit.Assertions.Assert (
         Get (B, (5, 5)) = Black and Get (B, (1, 1)) = Black, "Fill outside");

      Fill (B, ((-2, -2), (4, 4)), (9, 9, 9, 0));
      AUnit.Assertions.Assert (
         Get (B, (0, 0)) = (9, 9, 9, 255), "Fill clipped, alpha ignored");

      Clear (B, Black);
      Fill_Blend (B, ((0, 0), (20, 10)), (255, 255, 255, 128));
      AUnit.Assertions.Assert (
         Get (B, (10, 5)).R in 127 .. 129, "Fill_Blend");

      declare
         S : Buffer (1, 1);  --  2 x 2 white
      begin
         Clear (S, White);
         Clear (B, Black);
         Blit (B, S, (19, 9));
         AUnit.Assertions.Assert (
            Get (B, (19, 9)) = White and Get (B, (18, 8)) = Black,
            "Blit clipped corner");
         Blit (B, S, (100, 100));
         AUnit.Assertions.Assert (
            Get (B, (19, 9)) = White, "Blit fully outside is no-op");
      end;
   end Test_Framebuffer;

   procedure Test_Events
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      E : Event := No_Event;
      M : constant Modifiers :=
        (Shift => True, Ctrl => True, others => False);
      B : constant Button_State := [Left => True, others => False];
   begin
      AUnit.Assertions.Assert
        (E.Kind = None and then E.Window = No_Window, "Empty event");

      E := Key_Event (Key_A, Down => True, Mods => M);
      AUnit.Assertions.Assert
        (E.Kind = Key_Down and then E.Key = Key_A
         and then E.Mods = M and then not E.Repeat, "Key press payload");

      E := Key_Event (Key_A, Down => True, Repeat => True);
      AUnit.Assertions.Assert
        (E.Kind = Key_Down and then E.Repeat, "Key repeat payload");

      E := Key_Event (Key_A, Down => False);
      AUnit.Assertions.Assert
        (E.Kind = Key_Up and then E.Key = Key_A
         and then E.Mods = No_Modifiers, "Key release payload");

      E := (Kind => Text_Input, Time => 5, Window => 1,
            Text => "abc ", Length => 3);
      AUnit.Assertions.Assert
        (E.Kind = Text_Input and then E.Text (1 .. E.Length) = "abc",
         "Text input payload");

      E := Move_Event (40, 50);
      AUnit.Assertions.Assert
        (E.Kind = Mouse_Move and then E.At_Pos = (40, 50)
         and then E.Delta_X = 0 and then E.Delta_Y = 0,
         "Mouse movement constructor");

      E := (Kind => Mouse_Move, Time => 10, Window => 1,
            At_Pos => (100, 80), Delta_X => 20, Delta_Y => -10,
            Held => B);
      AUnit.Assertions.Assert
        (E.Kind = Mouse_Move and then E.At_Pos = (100, 80)
         and then E.Delta_X = 20 and then E.Delta_Y = -10
         and then E.Held = B, "Mouse movement payload");

      E := Button_Event (Left, Down => True, X => 30, Y => 40);
      AUnit.Assertions.Assert
        (E.Kind = Mouse_Down and then E.Button = Left
         and then E.Where = (30, 40) and then E.Clicks = 1,
         "Mouse press payload");

      E := Button_Event (Right, Down => False, X => 60, Y => 70);
      AUnit.Assertions.Assert
        (E.Kind = Mouse_Up and then E.Button = Right
         and then E.Where = (60, 70), "Mouse release payload");

      E := (Kind => Mouse_Wheel, Time => 20, Window => 1,
            Wheel_X => 0, Wheel_Y => -1, Wheel_At => (50, 60));
      AUnit.Assertions.Assert
        (E.Kind = Mouse_Wheel and then E.Wheel_X = 0
         and then E.Wheel_Y = -1 and then E.Wheel_At = (50, 60),
         "Mouse wheel payload");

      E := Resize_Event (800, 600);
      AUnit.Assertions.Assert
        (E.Kind = Window_Resized and then E.Size = (800, 600),
         "Resize payload");

      E := (Kind => Window_Close, Time => 50, Window => 2);
      AUnit.Assertions.Assert
        (E.Kind = Window_Close and then E.Time = 50
         and then E.Window = 2, "Close payload");

      E := Quit_Event;
      AUnit.Assertions.Assert (E.Kind = Quit, "Quit event");
   end Test_Events;

   procedure Register (T : in out Base_Tests.Base_Test) is
   begin
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Types'Access, "UT: Types");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Blend'Access, "UT: Blend");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Framebuffer'Access, "UT: Framebuffer");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Events'Access, "UT: Events");
   end Register;

end Common_Unit_Tests;
