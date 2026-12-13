with AUnit.Assertions; use AUnit.Assertions;
with AUnit.Test_Cases;
with Bedrock.Screen; use Bedrock.Screen;
with Bedrock.Colors; use Bedrock.Colors;
with Portal.Framebuffer; use Portal.Framebuffer;
with Portal.Input; use Portal.Input;
with Portal.Keymap; use Portal.Keymap;

package body Common_Unit_Tests is
   procedure Test_Dimensions
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Bounds
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Pixel_Access
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Clear
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Clipping
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Empty_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Opaque_Fill
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Blended_Fill
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Blit
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Clipped_Blit
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Empty_Event
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Keyboard_Events
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Button_Events
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Motion_Event
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Resize_Event
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Close_Event
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Keymap
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Keymap_Padding
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Unknown_Key
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Types
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Blend
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Scroll_Event
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Text_Event
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Window_Event_Kinds
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Dimensions
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      B : Buffer (9, 19);
      S : Buffer (0, 0);
   begin
      Clear (B, Black);
      Clear (S, Black);
      Assert (Width (B) = 20 and Height (B) = 10, "Rectangular dimensions");
      Assert (Width (S) = 1 and Height (S) = 1, "Single pixel dimensions");
      Assert (B.Data'First (1) = 0 and B.Data'First (2) = 0, "Zero origin");
      Assert (B.Data'Last (1) = 9 and B.Data'Last (2) = 19, "Last indices");
   end Test_Dimensions;

   procedure Test_Bounds
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      B : Buffer (9, 19);
   begin
      Clear (B, Black);
      Assert (In_Bounds (B, (0, 0)) and In_Bounds (B, (19, 9)), "Corners");
      Assert (In_Bounds (B, (0, 9)) and In_Bounds (B, (19, 0)), "Other corners");
      Assert (not In_Bounds (B, (-1, 0)), "Left boundary");
      Assert (not In_Bounds (B, (0, -1)), "Top boundary");
      Assert (not In_Bounds (B, (20, 9)), "Right boundary");
      Assert (not In_Bounds (B, (19, 10)), "Bottom boundary");
   end Test_Bounds;

   procedure Test_Pixel_Access
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      B : Buffer (2, 3);
      C : constant Color := (10, 20, 30, 40);
   begin
      Clear (B, Black);
      Put (B, (3, 2), C);
      Put (B, (0, 0), White);
      Assert (Get (B, (3, 2)) = C, "Last pixel RGBA");
      Assert (Get (B, (0, 0)) = White, "First pixel");
      Assert (Get (B, (2, 2)) = Black, "Neighbor unchanged");
      Assert (Width (B) = 4 and Height (B) = 3, "Dimensions preserved");
   end Test_Pixel_Access;

   procedure Test_Clear
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      B : Buffer (2, 4);
      C : constant Color := (12, 34, 56, 78);
   begin
      Clear (B, White);
      Clear (B, C);
      for Y in 0 .. B.Height loop
         for X in 0 .. B.Width loop
            Assert (Get (B, (Pixels (X), Pixels (Y))) = C, "Clear pixel");
         end loop;
      end loop;
      Assert (Width (B) = 5 and Height (B) = 3, "Clear dimensions");
   end Test_Clear;

   procedure Test_Clipping
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      B : Buffer (9, 19);
      X0, Y0, X1, Y1 : Extent;
      Empty : Boolean;
   begin
      Clear (B, Black);
      Clip (B, ((2, 3), (4, 2)), X0, Y0, X1, Y1, Empty);
      Assert (not Empty and X0 = 2 and Y0 = 3 and X1 = 5 and Y1 = 4,
              "Inclusive contained bounds");
      Clip (B, ((-5, -5), (10, 10)), X0, Y0, X1, Y1, Empty);
      Assert (not Empty and X0 = 0 and Y0 = 0 and X1 = 4 and Y1 = 4,
              "Top-left clipping");
      Clip (B, ((15, 5), (100, 100)), X0, Y0, X1, Y1, Empty);
      Assert (not Empty and X0 = 15 and Y0 = 5 and X1 = 19 and Y1 = 9,
              "Bottom-right clipping");
   end Test_Clipping;

   procedure Test_Empty_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      B : Buffer (9, 19);
      X0, Y0, X1, Y1 : Extent;
      Empty : Boolean;
   begin
      Clear (B, Black);
      Clip (B, ((30, 30), (5, 5)), X0, Y0, X1, Y1, Empty);
      Assert (Empty and X0 = 0 and Y0 = 0 and X1 = 0 and Y1 = 0,
              "Outside right/bottom");
      Clip (B, ((-5, -5), (5, 5)), X0, Y0, X1, Y1, Empty);
      Assert (Empty, "Touching only, no intersection");
      Clip (B, ((2, 2), (0, 5)), X0, Y0, X1, Y1, Empty);
      Assert (Empty, "Zero width");
      Clip (B, ((2, 2), (5, 0)), X0, Y0, X1, Y1, Empty);
      Assert (Empty, "Zero height");
   end Test_Empty_Clip;

   procedure Test_Opaque_Fill
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      B : Buffer (5, 5);
      C : constant Color := (9, 9, 9, 255);
   begin
      Clear (B, Black);
      Fill (B, ((-2, -2), (4, 4)), (9, 9, 9, 0));
      Fill (B, ((2, 2), (3, 3)), White);
      Fill (B, ((20, 20), (1, 1)), White);
      for Y in 0 .. B.Height loop
         for X in 0 .. B.Width loop
            Assert
              (Get (B, (Pixels (X), Pixels (Y))) =
                 (if X <= 1 and Y <= 1 then C
                  elsif X in 2 .. 4 and Y in 2 .. 4 then White
                  else Black), "Opaque clipped fill or exterior");
         end loop;
      end loop;
      Assert (Width (B) = 6 and Height (B) = 6, "Fill dimensions");
   end Test_Opaque_Fill;

   procedure Test_Blended_Fill
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      B : Buffer (3, 3);
      C : Color;
   begin
      Clear (B, Black);
      Fill_Blend (B, ((-1, -1), (3, 3)), (255, 255, 255, 128));
      for Y in 0 .. B.Height loop
         for X in 0 .. B.Width loop
            C := Get (B, (Pixels (X), Pixels (Y)));
            if X <= 1 and Y <= 1 then
               Assert (C.R in 127 .. 129 and C.G = C.R and C.B = C.R
                       and C.A = 255, "Partial alpha");
            else
               Assert (C = Black, "Blended fill exterior");
            end if;
         end loop;
      end loop;
      C := Get (B, (0, 0));
      Fill_Blend (B, ((0, 0), (4, 4)), (255, 0, 0, 0));
      Assert (Get (B, (0, 0)) = C, "Transparent no-op");
      Fill_Blend (B, ((3, 3), (1, 1)), White);
      Assert (Get (B, (3, 3)) = White, "Opaque blend");
   end Test_Blended_Fill;

   procedure Test_Blit
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      B : Buffer (3, 4);
      S : Buffer (1, 2);
      Red : constant Color := (255, 0, 0, 255);
      Green : constant Color := (0, 255, 0, 255);
      C : Color;
   begin
      Clear (B, Black);
      Clear (S, White);
      Put (S, (0, 0), Red);
      Put (S, (2, 0), Green);
      Put (S, (1, 1), (255, 0, 0, 128));
      Put (S, (2, 1), (255, 0, 0, 0));
      Blit (B, S, (1, 1));
      Assert (Get (B, (1, 1)) = Red, "Top-left source");
      Assert (Get (B, (3, 1)) = Green, "Top-right source");
      Assert (Get (B, (1, 2)) = White, "Second row");
      C := Get (B, (2, 2));
      Assert (C.R in 127 .. 129 and C.G = 0 and C.B = 0 and C.A = 255,
              "Partial source alpha");
      Assert (Get (B, (3, 2)) = Black, "Transparent source");
      Assert (Get (B, (0, 1)) = Black and Get (B, (4, 2)) = Black,
              "Exterior pixels");
      Assert (Width (B) = 5 and Height (B) = 4, "Blit dimensions");
   end Test_Blit;

   procedure Test_Clipped_Blit
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      B : Buffer (1, 2);
      S : Buffer (3, 3);
      Red : constant Color := (255, 0, 0, 255);
   begin
      Clear (B, Black);
      Clear (S, White);
      Put (S, (1, 1), Red);
      Blit (B, S, (-1, -1));
      Assert (Get (B, (0, 0)) = Red, "Negative offset source index");
      Assert (Get (B, (2, 1)) = White, "Oversized source clipped");
      Clear (B, Black);
      Blit (B, S, (2, 1));
      Assert (Get (B, (2, 1)) = White and Get (B, (1, 0)) = Black,
              "Bottom-right clipping");
      Blit (B, S, (100, 100));
      Assert (Get (B, (2, 1)) = White and Get (B, (0, 0)) = Black,
              "Fully outside no-op");
   end Test_Clipped_Blit;

   procedure Test_Empty_Event
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      E : constant Event := No_Event;
   begin
      Assert (E.Kind = None and then E.Window = No_Window, "Empty event");
   end Test_Empty_Event;

   procedure Test_Keyboard_Events
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      E : Event;
      M : constant Modifiers := (Shift => True, Ctrl => True, others => False);
   begin
      E := Key_Event (Key_A, Down => True, Mods => M);
      Assert (E.Kind = Key_Down and then E.Key = Key_A
              and then E.Mods = M and then not E.Repeat, "Press payload");
      E := Key_Event (Key_A, Down => True, Repeat => True);
      Assert (E.Kind = Key_Down and then E.Repeat, "Repeat payload");
      E := Key_Event (Key_A, Down => False);
      Assert (E.Kind = Key_Up and then E.Key = Key_A
              and then E.Mods = No_Modifiers, "Release payload");
   end Test_Keyboard_Events;

   procedure Test_Button_Events
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      E : Event;
   begin
      E := Button_Event (Left, Down => True, X => 30, Y => 40);
      Assert (E.Kind = Mouse_Down and then E.Button = Left
              and then E.Where = (30, 40) and then E.Clicks = 1, "Press");
      E := Button_Event (Right, Down => False, X => 60, Y => 70);
      Assert (E.Kind = Mouse_Up and then E.Button = Right
              and then E.Where = (60, 70), "Release");
   end Test_Button_Events;

   procedure Test_Motion_Event
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      E : Event;
      B : constant Button_State := [Left => True, others => False];
   begin
      E := Move_Event (40, 50);
      Assert (E.Kind = Mouse_Move and then E.At_Pos = (40, 50)
              and then E.Delta_X = 0 and then E.Delta_Y = 0, "Default movement");
      E := (Kind => Mouse_Move, Time => 10, Window => 1,
            At_Pos => (100, 80), Delta_X => 20, Delta_Y => -10, Held => B);
      Assert (E.Kind = Mouse_Move and then E.At_Pos = (100, 80)
              and then E.Delta_X = 20 and then E.Delta_Y = -10
              and then E.Held = B, "Motion payload");
   end Test_Motion_Event;

   procedure Test_Resize_Event
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      E : constant Event := Resize_Event (800, 600);
   begin
      Assert (E.Kind = Window_Resized and then E.Size = (800, 600), "Resize");
   end Test_Resize_Event;

   procedure Test_Close_Event
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      E : constant Event := (Kind => Window_Close, Time => 50, Window => 2);
   begin
      Assert (E.Time = 50 and E.Window = 2, "Close");
   end Test_Close_Event;

   procedure Test_Keymap
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      type Mapping is record
         Name : Key_Name;
         Code : Key;
      end record;
      type Mapping_Array is array (Positive range <>) of Mapping;
      Cases : constant Mapping_Array :=
        [("AD01", Key_Q),
         ("AD02", Key_W),
         ("AD03", Key_E),
         ("AD04", Key_R),
         ("AD05", Key_T),
         ("AD06", Key_Y),
         ("AD07", Key_U),
         ("AD08", Key_I),
         ("AD09", Key_O),
         ("AD10", Key_P),
         ("AC01", Key_A),
         ("AC02", Key_S),
         ("AC03", Key_D),
         ("AC04", Key_F),
         ("AC05", Key_G),
         ("AC06", Key_H),
         ("AC07", Key_J),
         ("AC08", Key_K),
         ("AC09", Key_L),
         ("AB01", Key_Z),
         ("AB02", Key_X),
         ("AB03", Key_C),
         ("AB04", Key_V),
         ("AB05", Key_B),
         ("AB06", Key_N),
         ("AB07", Key_M),
         ("AE01", Key_1),
         ("AE02", Key_2),
         ("AE03", Key_3),
         ("AE04", Key_4),
         ("AE05", Key_5),
         ("AE06", Key_6),
         ("AE07", Key_7),
         ("AE08", Key_8),
         ("AE09", Key_9),
         ("AE10", Key_0),
         ("FK01", Key_F1),
         ("FK02", Key_F2),
         ("FK03", Key_F3),
         ("FK04", Key_F4),
         ("FK05", Key_F5),
         ("FK06", Key_F6),
         ("FK07", Key_F7),
         ("FK08", Key_F8),
         ("FK09", Key_F9),
         ("FK10", Key_F10),
         ("FK11", Key_F11),
         ("FK12", Key_F12),
         ("KP0 ", Key_KP_0),
         ("KP1 ", Key_KP_1),
         ("KP2 ", Key_KP_2),
         ("KP3 ", Key_KP_3),
         ("KP4 ", Key_KP_4),
         ("KP5 ", Key_KP_5),
         ("KP6 ", Key_KP_6),
         ("KP7 ", Key_KP_7),
         ("KP8 ", Key_KP_8),
         ("KP9 ", Key_KP_9),
         ("AE11", Key_Minus),
         ("AE12", Key_Equals),
         ("AD11", Key_Left_Bracket),
         ("AD12", Key_Right_Bracket),
         ("BKSL", Key_Backslash),
         ("AC10", Key_Semicolon),
         ("AC11", Key_Apostrophe),
         ("TLDE", Key_Grave),
         ("AB08", Key_Comma),
         ("AB09", Key_Period),
         ("AB10", Key_Slash),
         ("RTRN", Key_Return),
         ("ESC ", Key_Escape),
         ("BKSP", Key_Backspace),
         ("TAB ", Key_Tab),
         ("SPCE", Key_Space),
         ("INS ", Key_Insert),
         ("DELE", Key_Delete),
         ("HOME", Key_Home),
         ("END ", Key_End),
         ("PGUP", Key_Page_Up),
         ("PGDN", Key_Page_Down),
         ("LEFT", Key_Left),
         ("RGHT", Key_Right),
         ("UP  ", Key_Up),
         ("DOWN", Key_Down),
         ("LFSH", Key_Left_Shift),
         ("RTSH", Key_Right_Shift),
         ("LCTL", Key_Left_Ctrl),
         ("RCTL", Key_Right_Ctrl),
         ("LALT", Key_Left_Alt),
         ("RALT", Key_Right_Alt),
         ("LWIN", Key_Left_Super),
         ("RWIN", Key_Right_Super),
         ("CAPS", Key_Caps_Lock),
         ("KPDV", Key_KP_Divide),
         ("KPMU", Key_KP_Multiply),
         ("KPSU", Key_KP_Minus),
         ("KPAD", Key_KP_Plus),
         ("KPEN", Key_KP_Enter),
         ("KPDL", Key_KP_Period),
         ("PRSC", Key_Print_Screen),
         ("SCLK", Key_Scroll_Lock),
         ("PAUS", Key_Pause),
         ("MENU", Key_Menu)];
   begin
      for Item of Cases loop
         Assert (Key_From_Name (Item.Name) = Item.Code, "Keymap " & Item.Name);
      end loop;
   end Test_Keymap;

   procedure Test_Keymap_Padding
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (Key_From_Name ("ESC" & ASCII.NUL) = Key_Escape, "Escape padding");
      Assert (Key_From_Name ("UP" & ASCII.NUL & ASCII.NUL) = Key_Up, "Up padding");
      Assert (Key_From_Name ("ESC ") = Key_Escape, "Space padding");
   end Test_Keymap_Padding;

   procedure Test_Unknown_Key
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (Key_From_Name ("ZZZZ") = Key_Unknown, "Unknown key");
      Assert (Key_From_Name ("    ") = Key_Unknown, "Blank key");
   end Test_Unknown_Key;

   procedure Test_Types
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (Color'Size = 32, "RGBA32");
      Assert (Modifiers'Size = 8, "Modifier bits");
      Assert (Pixels'Size = 16, "Signed coordinates");
   end Test_Types;

   procedure Test_Blend
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Red : constant Color := (255, 0, 0, 255);
      Blue : constant Color := (0, 0, 255, 255);
      Mixed : constant Color := Blend ((255, 0, 0, 128), Blue);
   begin
      Assert (Blend (Red, Blue) = Red, "Opaque over");
      Assert (Blend ((255, 0, 0, 0), Blue) = Blue, "Transparent over");
      Assert (Mixed.R in 127 .. 129 and Mixed.B in 126 .. 128
              and Mixed.G = 0 and Mixed.A = 255, "Partial blend");
      Assert (Blend ((255, 255, 255, 254), White) = White, "Upper channels");
      Assert (Blend ((0, 0, 0, 1), Black) = Black, "Lower channels");
   end Test_Blend;

   procedure Test_Scroll_Event
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      E : constant Event :=
        (Kind => Mouse_Wheel, Time => 20, Window => 1,
         Wheel_X => 1, Wheel_Y => -1, Wheel_At => (50, 60));
   begin
      Assert (E.Wheel_X = 1 and then E.Wheel_Y = -1
        and then E.Wheel_At = (50, 60), "Scroll");
   end Test_Scroll_Event;

   procedure Test_Text_Event
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      UTF8 : constant String := Character'Val (16#C3#) & Character'Val (16#A9#);
      E : Event;
   begin
      E := (Kind => Text_Input, Time => 5, Window => 1,
            Text => "abc ", Length => 3);
      Assert (E.Kind = Text_Input and then E.Text (1 .. E.Length) = "abc",
              "ASCII payload");
      E := (Kind => Text_Input, Time => 6, Window => 1,
            Text => UTF8 & "  ", Length => 2);
      Assert (E.Kind = Text_Input and then E.Length = 2
              and then E.Text (1 .. E.Length) = UTF8, "UTF8 bytes only");
   end Test_Text_Event;

   procedure Test_Window_Event_Kinds
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      E : Event;
   begin
      E := (Kind => Mouse_Enter, Time => 1, Window => 1);
      Assert (E.Kind = Mouse_Enter and E.Window = 1, "Enter");
      E := (Kind => Mouse_Leave, Time => 2, Window => 1);
      Assert (E.Kind = Mouse_Leave and E.Window = 1, "Leave");
      E := (Kind => Window_Focus_Out, Time => 3, Window => 1);
      Assert (E.Kind = Window_Focus_Out and E.Window = 1, "Focus");
      E := Quit_Event;
      Assert (E.Kind = Quit, "Quit");
   end Test_Window_Event_Kinds;

   procedure Register (T : in out Base_Tests.Base_Test) is
   begin
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Dimensions'Access, "UT-001: Dimensions");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Bounds'Access, "UT-002: Bounds");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Pixel_Access'Access, "UT-003: Pixel Access");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Clear'Access, "UT-004: Clear");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Clipping'Access, "UT-005: Clipping");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Empty_Clip'Access, "UT-006: Empty Clip");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Opaque_Fill'Access, "UT-007: Opaque Fill");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Blended_Fill'Access, "UT-008: Blended Fill");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Blit'Access, "UT-009: Blit");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Clipped_Blit'Access, "UT-010: Clipped Blit");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Empty_Event'Access, "UT-011: Empty Event");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Keyboard_Events'Access, "UT-012: Keyboard Events");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Button_Events'Access, "UT-013: Button Events");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Motion_Event'Access, "UT-014: Motion Event");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Resize_Event'Access, "UT-015: Resize Event");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Close_Event'Access, "UT-016: Close Event");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Keymap'Access, "UT-017: Keymap");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Keymap_Padding'Access, "UT-018: Keymap Padding");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Unknown_Key'Access, "UT-019: Unknown Key");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Types'Access, "UT-035: Types");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Blend'Access, "UT-036: Blend");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Scroll_Event'Access, "UT-037: Scroll Event");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Text_Event'Access, "UT-038: Text Event");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Window_Event_Kinds'Access, "UT-039: Window Event Kinds");
   end Register;
end Common_Unit_Tests;
