with AUnit.Assertions;
with AUnit.Test_Cases;
with Bedrock.Screen; use Bedrock.Screen;
with Portal.Backend; use Portal.Backend;
with Portal.Framebuffer; use Portal.Framebuffer;
with Portal.Input; use Portal.Input;
with Ada.Unchecked_Deallocation;
with Ada.Real_Time;

package body Common_Integration_Tests is

   procedure Test_Backend_Queue (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Backend_Lifecycle
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Queue_Capacity
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Cursor_Lifecycle
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Window_Resize
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Presentation
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Timing
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Event_Wait
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Window_Capacity
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Mouse_Event_Queue
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Backend_Queue (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      OK : Boolean;
      E  : Event;
      W  : Window_Id;
   begin
      Initialize (OK);
      AUnit.Assertions.Assert (OK and Is_Initialized, "Initialize");
      Create_Window ("t", (10, 10), (others => <>), W);
      AUnit.Assertions.Assert (
         W /= No_Window and Is_Open (W), "Create_Window");
      AUnit.Assertions.Assert (Get_Size (W) = (10, 10), "Get_Size");
      Push ((Kind => Mouse_Enter, Time => 1, Window => W));
      Push ((Kind => Mouse_Leave, Time => 2, Window => W));
      Poll (E);
      AUnit.Assertions.Assert (E.Kind = Mouse_Enter, "Push/Poll order 1");
      Poll (E);
      AUnit.Assertions.Assert (E.Kind = Mouse_Leave, "Push/Poll order 2");
      Set_Clipboard ("hello");
      declare
         S : String (1 .. 16);
         L : Natural;
      begin
         Get_Clipboard (S, L);
         AUnit.Assertions.Assert (
            S (1 .. L) = "hello", "clipboard round trip");
      end;
      Destroy_Window (W);
      AUnit.Assertions.Assert (not Is_Open (W), "Destroy_Window");
      Finalize;
      AUnit.Assertions.Assert (not Is_Initialized, "Finalize");
   end Test_Backend_Queue;

   procedure Test_Backend_Lifecycle
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);

      OK : Boolean;
      W1 : Window_Id;
      W2 : Window_Id;
      E  : Event;
      S  : String (1 .. 16);
      L  : Natural;
   begin
      --  Start the first backend session.
      Initialize (OK);
      AUnit.Assertions.Assert
        (OK and then Is_Initialized, "Initial initialization failed");

      --  Create two windows.
      Create_Window
        ("Lifecycle 1", (320, 240),
         (Hidden => True, others => <>), W1);

      Create_Window
        ("Lifecycle 2", (320, 240),
         (Hidden => True, others => <>), W2);

      AUnit.Assertions.Assert
        (W1 /= No_Window and then Is_Open (W1),
         "First window creation failed");

      AUnit.Assertions.Assert
        (W2 /= No_Window and then Is_Open (W2),
         "Second window creation failed");

      AUnit.Assertions.Assert
        (W1 /= W2, "Window identifiers must be distinct");

      --  Leave application state behind intentionally.
      Set_Clipboard ("previous session");

      Push ((Kind => Quit, Time => 0, Window => No_Window));

      --  Finalize without explicitly destroying the windows.
      Finalize;

      AUnit.Assertions.Assert
        (not Is_Initialized, "Backend remains initialized");

      AUnit.Assertions.Assert
        (not Is_Open (W1), "First window remains open");

      AUnit.Assertions.Assert
        (not Is_Open (W2), "Second window remains open");

      AUnit.Assertions.Assert
        (Now = 0, "Clock must return zero after finalization");

      --  Start a second backend session.
      Initialize (OK);

      AUnit.Assertions.Assert
        (OK and then Is_Initialized, "Reinitialization failed");

      --  No events should remain from the previous session.
      Poll (E);

      AUnit.Assertions.Assert
        (E.Kind = None, "Event queue was not reset");

      --  Verify that input state has been reset.
      for K in Key loop
         AUnit.Assertions.Assert
           (not Is_Key_Down (K), "Stale keyboard state");
      end loop;

      AUnit.Assertions.Assert
        (Mouse_Buttons = [Mouse_Button'Range => False],
         "Stale mouse button state");

      AUnit.Assertions.Assert
        (Current_Modifiers = No_Modifiers,
         "Stale modifier state");
      for Id in Valid_Gamepad_Id loop
         AUnit.Assertions.Assert
           (not Gamepad (Id).Connected, "Disconnected gamepad fallback");
      end loop;

      --  Verify that the local clipboard has been reset.
      Get_Clipboard (S, L);

      AUnit.Assertions.Assert
        (L = 0, "Clipboard was not reset");

      --  Verify that window slots can be reused.
      Create_Window
        ("Lifecycle 3", (320, 240),
         (Hidden => True, others => <>), W1);

      AUnit.Assertions.Assert
        (W1 /= No_Window and then Is_Open (W1),
         "Window creation after reinitialization failed");

      Destroy_Window (W1);

      AUnit.Assertions.Assert
        (not Is_Open (W1), "Window destruction failed");

      Finalize;

      AUnit.Assertions.Assert
        (not Is_Initialized, "Second finalization failed");

   exception
      when others =>
         if Is_Initialized then
            Finalize;
         end if;

         raise;
   end Test_Backend_Lifecycle;

   procedure Test_Queue_Capacity
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);

      OK : Boolean;
      E  : Event;
   begin
      Initialize (OK);
      AUnit.Assertions.Assert (OK, "Initialization failed");

      --  Fill the event queue.
      for I in 1 .. 256 loop
         Push ((Kind => Quit, Time => Ticks (I),
                Window => No_Window));
      end loop;

      --  Verify that overflow does not overwrite existing events.
      Push ((Kind => Quit, Time => 999,
             Window => No_Window));

      --  Remove the first half of the queue.
      for I in 1 .. 128 loop
         Poll (E);

         AUnit.Assertions.Assert
           (E.Kind = Quit and then E.Time = Ticks (I),
            "Incorrect FIFO ordering");
      end loop;

      --  Refill the queue, forcing the ring buffer to wrap.
      for I in 257 .. 384 loop
         Push ((Kind => Quit, Time => Ticks (I),
                Window => No_Window));
      end loop;

      --  Verify the remaining events.
      for I in 129 .. 384 loop
         Poll (E);

         AUnit.Assertions.Assert
           (E.Kind = Quit and then E.Time = Ticks (I),
            "Incorrect ordering after queue wraparound");
      end loop;

      --  Verify that the queue is empty.
      Poll (E);

      AUnit.Assertions.Assert
        (E.Kind = None, "Queue should be empty");

      Finalize;

   exception
      when others =>
         if Is_Initialized then
            Finalize;
         end if;

         raise;
   end Test_Queue_Capacity;

   procedure Test_Cursor_Lifecycle
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);

      OK : Boolean;
      W1 : Window_Id;
      W2 : Window_Id;
   begin
      Initialize (OK);

      AUnit.Assertions.Assert
        (OK, "Initialization failed");

      Create_Window
        ("Cursor Test A", (320, 240),
         (Hidden => True, others => <>), W1);

      Create_Window
        ("Cursor Test B", (320, 240),
         (Hidden => True, others => <>), W2);

      AUnit.Assertions.Assert
        (W1 /= No_Window and then W2 /= No_Window,
         "Window creation failed");

      --  Exercise every supported cursor shape.
      for Shape in Cursor_Shape loop
         Set_Cursor (W1, Shape);
      end loop;

      --  Configure separate windows.
      Set_Cursor (W1, Crosshair);
      Set_Cursor (W2, Hand);

      --  Repeated visibility operations.
      Set_Cursor_Visible (False);
      Set_Cursor_Visible (False);
      Set_Cursor_Visible (False);

      --  Change a cursor while hidden.
      Set_Cursor (W1, I_Beam);

      Set_Cursor_Visible (True);
      Set_Cursor_Visible (True);

      --  Finalize while the cursor is hidden.
      Set_Cursor_Visible (False);

      Finalize;

      AUnit.Assertions.Assert
        (not Is_Initialized, "Finalization failed");

      --  Verify that the backend remains reusable.
      Initialize (OK);

      AUnit.Assertions.Assert
        (OK, "Reinitialization failed");

      Create_Window
        ("Cursor Test C", (320, 240),
         (Hidden => True, others => <>), W1);

      AUnit.Assertions.Assert
        (W1 /= No_Window, "Window recreation failed");

      Set_Cursor (W1, Arrow);
      Set_Cursor_Visible (True);

      Destroy_Window (W1);
      Finalize;

   exception
      when others =>
         if Is_Initialized then
            Set_Cursor_Visible (True);
            Finalize;
         end if;

         raise;
   end Test_Cursor_Lifecycle;

   procedure Test_Window_Resize
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);

      OK : Boolean;
      W  : Window_Id;
      E  : Event;

      procedure Expect_Resize
        (Expected : Bedrock.Screen.Size);

      procedure Expect_Resize
        (Expected : Bedrock.Screen.Size)
      is
      begin
         for I in 1 .. 100 loop
            Wait (E, 20);

            if E.Kind = Window_Resized
              and then E.Window = W
              and then E.Size = Expected
            then
               AUnit.Assertions.Assert
                 (Get_Size (W) = Expected,
                  "Incorrect size after resize");

               return;
            end if;
         end loop;

         AUnit.Assertions.Assert
           (False, "Expected resize event was not received");
      end Expect_Resize;

   begin
      Initialize (OK);

      AUnit.Assertions.Assert
        (OK, "Initialization failed");

      Create_Window
        ("PAL Resize Test", (320, 240),
         (Hidden => True,
          Resizable => True,
          others => <>), W);

      AUnit.Assertions.Assert
        (W /= No_Window, "Window creation failed");

      AUnit.Assertions.Assert
        (Get_Size (W) = (320, 240),
         "Incorrect initial window size");

      --  Increase both dimensions.
      Set_Size (W, (640, 480));
      Expect_Resize ((640, 480));

      --  Decrease both dimensions.
      Set_Size (W, (400, 300));
      Expect_Resize ((400, 300));

      --  Resize to a non-square aspect ratio.
      Set_Size (W, (800, 400));
      Expect_Resize ((800, 400));

      --  Exercise the DPI scale query.
      AUnit.Assertions.Assert
        (Scale (W) in 50 .. 1000, "Unexpected DPI scale");

      Destroy_Window (W);

      AUnit.Assertions.Assert
        (not Is_Open (W), "Window destruction failed");

      Finalize;

   exception
      when others =>
         if Is_Initialized then
            Finalize;
         end if;

         raise;
   end Test_Window_Resize;

   procedure Test_Presentation
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);

      type Buffer_Access is access Buffer;

      procedure Free_Buffer is
        new Ada.Unchecked_Deallocation
          (Buffer, Buffer_Access);

      Frame : Buffer_Access := null;

      OK : Boolean;
      W  : Window_Id;

      procedure Present_Frames (W_Pixels, H_Pixels : Extent);

      procedure Present_Frames (W_Pixels, H_Pixels : Extent) is
      begin
         Free_Buffer (Frame);

         Frame := new Buffer
           (H_Pixels - 1, W_Pixels - 1);

         Clear (Frame.all, (255, 0, 0, 255));
         Present (W, Frame.all);

         Clear (Frame.all, (0, 255, 0, 255));
         Present (W, Frame.all);

         Clear (Frame.all, (0, 0, 255, 255));
         Present (W, Frame.all);
      end Present_Frames;

   begin
      Initialize (OK);

      AUnit.Assertions.Assert
        (OK, "Initialization failed");

      Create_Window
        ("PAL Presentation Test", (1280, 720),
         (Hidden => True, others => <>), W);

      AUnit.Assertions.Assert
        (W /= No_Window, "Window creation failed");

      --  Initial allocation.
      Present_Frames (320, 240);

      --  Grow the conversion buffer.
      Present_Frames (640, 480);

      --  Exercise a larger framebuffer.
      Present_Frames (1280, 720);

      --  Present smaller frames after growing the buffer.
      Present_Frames (320, 240);

      Free_Buffer (Frame);

      Destroy_Window (W);
      Finalize;

      --  Verify presentation after backend reinitialization.
      Initialize (OK);

      AUnit.Assertions.Assert
        (OK, "Reinitialization failed");

      Create_Window
        ("PAL Presentation Restart", (320, 240),
         (Hidden => True, others => <>), W);

      AUnit.Assertions.Assert
        (W /= No_Window, "Window recreation failed");

      Present_Frames (320, 240);

      Free_Buffer (Frame);

      Finalize;

   exception
      when others =>
         Free_Buffer (Frame);

         if Is_Initialized then
            Finalize;
         end if;

         raise;
   end Test_Presentation;

   procedure Test_Timing
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);

      OK : Boolean;
      T1, T2, T3 : Ticks;
   begin
      AUnit.Assertions.Assert (Now = 0, "Clock before initialization");
      Initialize (OK);

      AUnit.Assertions.Assert
        (OK, "Initialization failed");

      T1 := Now;

      Sleep (50);

      T2 := Now;

      AUnit.Assertions.Assert
        (T2 >= T1, "Clock moved backwards");

      AUnit.Assertions.Assert
        (T2 - T1 >= 30, "Insufficient elapsed time");

      Sleep (50);

      T3 := Now;

      AUnit.Assertions.Assert
        (T3 >= T2, "Clock moved backwards");

      AUnit.Assertions.Assert
        (T3 - T2 >= 30, "Insufficient elapsed time");

      Finalize;

      AUnit.Assertions.Assert
        (Now = 0, "Clock not reset after finalization");

   exception
      when others =>
         if Is_Initialized then
            Finalize;
         end if;

         raise;
   end Test_Timing;

   procedure Test_Event_Wait
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      use Ada.Real_Time;
      OK      : Boolean;
      E       : Event;
      Started : Ada.Real_Time.Time;
      Elapsed : Duration;
   begin
      Initialize (OK);
      AUnit.Assertions.Assert (OK, "Initialization failed");

      Push ((Kind => Quit, Time => 123, Window => No_Window));
      Started := Clock;
      Wait (E, 1000);
      Elapsed := To_Duration (Clock - Started);
      AUnit.Assertions.Assert
        (E.Kind = Quit and then E.Time = 123, "Wait lost queued event");
      AUnit.Assertions.Assert (Elapsed < 0.8, "Wait blocked on queued event");

      Started := Clock;
      Wait (E, 100);
      Elapsed := To_Duration (Clock - Started);
      AUnit.Assertions.Assert (E.Kind = None, "Empty wait returned an event");
      AUnit.Assertions.Assert
        (Elapsed in 0.09 .. 1.5, "Wait did not respect timeout");

      Started := Clock;
      Wait (E, 0);
      Elapsed := To_Duration (Clock - Started);
      AUnit.Assertions.Assert (E.Kind = None, "Empty zero wait");
      AUnit.Assertions.Assert (Elapsed < 0.2, "Zero wait blocked");

      Push ((Kind => Quit, Time => 456, Window => No_Window));
      Wait (E, 0);
      AUnit.Assertions.Assert
        (E.Kind = Quit and then E.Time = 456, "Zero wait lost queued event");
      Push ((Kind => Quit, Time => 456, Window => No_Window));
      Poll (E);
      AUnit.Assertions.Assert
        (E.Kind = Quit and then E.Time = 456, "Poll differs from zero wait");
      Finalize;
   exception
      when others =>
         if Is_Initialized then
            Finalize;
         end if;
         raise;
   end Test_Event_Wait;

   procedure Test_Window_Capacity
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      OK      : Boolean;
      Windows : array (Valid_Window_Id) of Window_Id :=
        [others => No_Window];
      Extra : Window_Id;
      Freed : Window_Id;
   begin
      Initialize (OK);
      AUnit.Assertions.Assert (OK, "Initialization failed");

      for I in Windows'Range loop
         Create_Window
           ("Capacity Test", (100, 100),
            (Hidden => True, others => <>), Windows (I));
         AUnit.Assertions.Assert
           (Windows (I) /= No_Window and then Is_Open (Windows (I)),
            "Creation failed before maximum capacity");
         for J in Windows'First .. I - 1 loop
            AUnit.Assertions.Assert
              (Windows (I) /= Windows (J), "Duplicate window ID");
         end loop;
      end loop;

      Create_Window
        ("Overflow", (100, 100), (Hidden => True, others => <>), Extra);
      AUnit.Assertions.Assert (Extra = No_Window, "Capacity overflow accepted");
      for Id of Windows loop
         AUnit.Assertions.Assert (Is_Open (Id), "Existing window lost");
      end loop;

      Freed := Windows (Windows'First);
      Destroy_Window (Freed);
      AUnit.Assertions.Assert (not Is_Open (Freed), "Window still open");
      Create_Window
        ("Replacement", (200, 150), (Hidden => True, others => <>), Extra);
      AUnit.Assertions.Assert
        (Extra /= No_Window and then Is_Open (Extra), "Slot not reusable");
      AUnit.Assertions.Assert (Get_Size (Extra) = (200, 150), "Stale dimensions");
      Windows (Windows'First) := Extra;

      for Id of Windows loop
         Destroy_Window (Id);
         AUnit.Assertions.Assert (not Is_Open (Id), "Window still open");
      end loop;
      Finalize;
   exception
      when others =>
         if Is_Initialized then
            Finalize;
         end if;
         raise;
   end Test_Window_Capacity;

   procedure Test_Mouse_Event_Queue
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      OK : Boolean;
      E  : Event;
      Down : constant Event :=
        Button_Event (Left, Down => True, X => 80, Y => 60);
      Up : constant Event :=
        Button_Event (Left, Down => False, X => 80, Y => 60);
   begin
      Initialize (OK);
      AUnit.Assertions.Assert (OK, "Initialization failed");
      Push (Down);
      Push (Up);
      Poll (E);
      AUnit.Assertions.Assert (E = Down, "Mouse press lost or corrupted");
      Poll (E);
      AUnit.Assertions.Assert (E = Up, "Mouse release lost or corrupted");
      Poll (E);
      AUnit.Assertions.Assert (E.Kind = None, "Unexpected queued event");
      Finalize;
   exception
      when others =>
         if Is_Initialized then
            Finalize;
         end if;
         raise;
   end Test_Mouse_Event_Queue;

   procedure Register (T : in out Base_Tests.Base_Test) is
   begin
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Backend_Queue'Access, "IT: Backend Queue");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Backend_Lifecycle'Access, "IT: Backend Lifecycle");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Queue_Capacity'Access, "IT: Queue Capacity");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Cursor_Lifecycle'Access, "IT: Cursor Lifecycle");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Window_Resize'Access, "IT: Window Resize");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Presentation'Access, "IT: Presentation");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Timing'Access, "IT: Timing");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Event_Wait'Access, "IT: Event Wait");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Window_Capacity'Access, "IT: Window Capacity");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Mouse_Event_Queue'Access, "IT: Mouse Event Queue");
   end Register;

end Common_Integration_Tests;
