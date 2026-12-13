with AUnit.Assertions; use AUnit.Assertions;
with AUnit.Test_Cases;
with Bedrock.Screen; use Bedrock.Screen;
with Portal.Input; use Portal.Input;
with Portal.Framebuffer; use Portal.Framebuffer;
with Portal.Event_Queue; use Portal.Event_Queue;
with Portal.Input_Math; use Portal.Input_Math;
with Portal.Pixel_Conversion; use Portal.Pixel_Conversion;
with Portal.Pixel_Format; use Portal.Pixel_Format;

package body Core_Component_Tests is
   procedure Test_Empty_Queue
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Queue_Roundtrip
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_FIFO
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Overflow
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Wraparound
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Queue_Reset
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Mouse_Delta
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Delta_Saturation
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Native_Channels
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Native_Row_Order
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Byte_Count
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Supported_Format
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Unsupported_Formats
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Empty_Queue
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Q : Portal.Event_Queue.Queue;
   begin
      Assert (Is_Empty (Q) and Count (Q) = 0, "Empty state");
   end Test_Empty_Queue;

   procedure Test_Queue_Roundtrip
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Q : Portal.Event_Queue.Queue;
      E : Event;
      Expected : constant Event := Button_Event (Left, Down => True, X => 30, Y => 40);
   begin
      Push (Q, Expected);
      Assert (Count (Q) = 1, "Single event");
      Pop (Q, E);
      Assert (E = Expected and Is_Empty (Q), "Full payload round trip");
   end Test_Queue_Roundtrip;

   procedure Test_FIFO
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Q : Portal.Event_Queue.Queue;
      E : Event;
   begin
      Push (Q, (Kind => Quit, Time => 1, Window => No_Window));
      Push (Q, (Kind => Quit, Time => 2, Window => No_Window));
      Push (Q, (Kind => Quit, Time => 3, Window => No_Window));
      for I in 1 .. 3 loop
         Pop (Q, E);
         Assert (E.Kind = Quit and E.Time = Ticks (I), "FIFO order");
      end loop;
      Assert (Is_Empty (Q), "Drained queue");
   end Test_FIFO;

   procedure Test_Overflow
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Q : Portal.Event_Queue.Queue;
      E : Event;
   begin
      for I in 1 .. 256 loop
         Push (Q, (Kind => Quit, Time => Ticks (I), Window => No_Window));
      end loop;
      Assert (Count (Q) = 256, "Capacity");
      Push (Q, (Kind => Quit, Time => 999, Window => No_Window));
      Assert (Count (Q) = 256, "New event discarded");
      for I in 1 .. 256 loop
         Pop (Q, E);
         Assert (E.Kind = Quit and E.Time = Ticks (I), "Overflow preserves events");
      end loop;
      Assert (Is_Empty (Q), "Drained");
   end Test_Overflow;

   procedure Test_Wraparound
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Q : Portal.Event_Queue.Queue;
      E : Event;
   begin
      for I in 1 .. 256 loop
         Push (Q, (Kind => Quit, Time => Ticks (I), Window => No_Window));
      end loop;
      for I in 1 .. 128 loop
         Pop (Q, E);
         Assert (E.Time = Ticks (I), "Initial segment");
      end loop;
      for I in 257 .. 384 loop
         Push (Q, (Kind => Quit, Time => Ticks (I), Window => No_Window));
      end loop;
      for I in 129 .. 384 loop
         Pop (Q, E);
         Assert (E.Time = Ticks (I), "Wrapped segment");
      end loop;
      Assert (Is_Empty (Q), "Drained wraparound");
   end Test_Wraparound;

   procedure Test_Queue_Reset
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Q : Portal.Event_Queue.Queue;
      E : Event;
   begin
      Push (Q, Quit_Event);
      Reset (Q);
      Assert (Is_Empty (Q), "Reset removes pending events");
      Push (Q, (Kind => Quit, Time => 99, Window => No_Window));
      Pop (Q, E);
      Assert (E.Time = 99 and Is_Empty (Q), "Reset allows reuse");
   end Test_Queue_Reset;

   procedure Test_Mouse_Delta
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (Mouse_Delta (150, 100) = 50, "Positive displacement");
      Assert (Mouse_Delta (100, 150) = -50, "Negative displacement");
      Assert (Mouse_Delta (100, 100) = 0, "Zero displacement");
   end Test_Mouse_Delta;

   procedure Test_Delta_Saturation
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (Mouse_Delta (Pixels'Last, Pixels'First) = Pixels'Last,
              "Positive saturation");
      Assert (Mouse_Delta (Pixels'First, Pixels'Last) = Pixels'First,
              "Negative saturation");
   end Test_Delta_Saturation;

   procedure Test_Native_Channels
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      F : Buffer (0, 0);
      D : Byte_Array (0 .. 3) := [others => 255];
   begin
      Clear (F, (12, 34, 56, 78));
      Convert (F, D);
      Assert (D = [56, 34, 12, 0], "BGRX including padding");
   end Test_Native_Channels;

   procedure Test_Native_Row_Order
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      F : Buffer (1, 2);
      D : Byte_Array (0 .. 27) := [others => 42];
   begin
      Clear (F, (0, 0, 0, 255));
      Put (F, (0, 0), (1, 2, 3, 4));
      Put (F, (1, 0), (5, 6, 7, 8));
      Put (F, (2, 0), (9, 10, 11, 12));
      Put (F, (0, 1), (13, 14, 15, 16));
      Put (F, (1, 1), (17, 18, 19, 20));
      Put (F, (2, 1), (21, 22, 23, 24));
      Convert (F, D);
      Assert (D = [3, 2, 1, 0, 7, 6, 5, 0, 11, 10, 9, 0,
                   15, 14, 13, 0, 19, 18, 17, 0, 23, 22, 21, 0,
                   42, 42, 42, 42], "Row-major BGRX and untouched tail");
   end Test_Native_Row_Order;

   procedure Test_Byte_Count
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (Required_Bytes (1, 1) = 4, "One pixel");
      Assert (Required_Bytes (640, 480) = 1_228_800, "VGA buffer");
      Assert (Valid_Byte_Count (Required_Bytes (640, 480)), "Valid byte count");
      Assert (not Valid_Byte_Count (0), "Zero rejected by existing guard");
      Assert (not Valid_Byte_Count (Long_Long_Integer (Natural'Last) + 1),
              "Above allocation index limit");
   end Test_Byte_Count;

   procedure Test_Supported_Format
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (Supported (24, 32, 0, 4, 16#FF0000#, 16#00FF00#, 16#0000FF#),
              "Supported probe format");
   end Test_Supported_Format;

   procedure Test_Unsupported_Formats
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (not Supported (16, 32, 0, 4, 16#FF0000#, 16#00FF00#, 16#0000FF#),
              "Depth");
      Assert (not Supported (24, 24, 0, 4, 16#FF0000#, 16#00FF00#, 16#0000FF#),
              "Bits per pixel");
      Assert (not Supported (24, 32, 1, 4, 16#FF0000#, 16#00FF00#, 16#0000FF#),
              "Byte order");
      Assert (not Supported (24, 32, 0, 8, 16#FF0000#, 16#00FF00#, 16#0000FF#),
              "Stride");
      Assert (not Supported (24, 32, 0, 4, 0, 16#00FF00#, 16#0000FF#), "Red mask");
      Assert (not Supported (24, 32, 0, 4, 16#FF0000#, 0, 16#0000FF#), "Green mask");
      Assert (not Supported (24, 32, 0, 4, 16#FF0000#, 16#00FF00#, 0), "Blue mask");
   end Test_Unsupported_Formats;

   procedure Register (T : in out Base_Tests.Base_Test) is
   begin
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Empty_Queue'Access, "UT-020: Empty Queue");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Queue_Roundtrip'Access, "UT-021: Queue Roundtrip");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_FIFO'Access, "UT-022: FIFO");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Overflow'Access, "UT-023: Overflow");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Wraparound'Access, "UT-024: Wraparound");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Queue_Reset'Access, "UT-025: Queue Reset");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Mouse_Delta'Access, "UT-026: Mouse Delta");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Delta_Saturation'Access, "UT-027: Delta Saturation");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Native_Channels'Access, "UT-028: Native Channels");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Native_Row_Order'Access, "UT-029: Native Row Order");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Byte_Count'Access, "UT-030: Byte Count");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Supported_Format'Access, "UT-031: Supported Format");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Unsupported_Formats'Access, "UT-032: Unsupported Formats");
   end Register;
end Core_Component_Tests;
