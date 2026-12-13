--  Win32 port of Portal.Backend. One window class, a WndProc that
--  translates messages into Portal events, StretchDIBits for Present.
--
--  NOT COMPILE-CHECKED where this seed was built (no MinGW). Build it
--  on Windows with `alr build` after `set PORTAL_PORT=win32`; expect a
--  handful of binding fixes, then open a PR. Milestones for the team:
--  Raw Input for mouse deltas, XInput for gamepads, real clipboard
--  (OpenClipboard/GetClipboardData), WM_UNICHAR / surrogate pairs for
--  text, per-monitor DPI awareness manifest.

with Portal.Desktop_Input;
with Portal.Dpi_Math;
with Portal.Local_Clipboard;
with Portal.Pixel_Conversion;
with Portal.Input_Math;
with Portal.Event_Queue;
with Interfaces;          use Interfaces;
with Interfaces.C;        use Interfaces.C;
with System;              use type System.Address;
with Portal.Win32;        use Portal.Win32;
with Ada.Unchecked_Deallocation;

package body Portal.Backend with SPARK_Mode => Off is

   Initialized : Boolean := False;
   Instance    : HINSTANCE;
   Class_Name  : constant String := "PortalWindow" & ASCII.NUL;
   Start       : Unsigned_64 := 0;

   type Window_Slot is record
      Open          : Boolean := False;
      Handle        : HWND := System.Null_Address;
      Size          : Bedrock.Screen.Size;
      Have_Mouse    : Boolean := False;
      Mouse_Tracked : Boolean := False;
      Last_X        : Pixels := 0;
      Last_Y        : Pixels := 0;
      Shape         : Cursor_Shape := Arrow;
      Style         : DWORD := WS_OVERLAPPEDWINDOW;
   end record;
   Slots : array (Valid_Window_Id) of Window_Slot;

   Pending : Portal.Event_Queue.Queue;

   Keys_Down : Portal.Desktop_Input.Key_State := [others => False];
   Buttons   : Button_State := [others => False];
   Text_Enabled : array (Valid_Window_Id) of Boolean := [others => False];
   Cursor_Visible : Boolean := True;

   Clipboard : Portal.Local_Clipboard.Storage (Max_Clipboard);

   subtype Byte_Array is Portal.Pixel_Conversion.Byte_Array;
   type Byte_Array_Access is access Byte_Array;

   procedure Free_Presentation_Data is
     new Ada.Unchecked_Deallocation
       (Byte_Array, Byte_Array_Access);

   Presentation_Data : Byte_Array_Access := null;

   function To_Address (N : Integer) return System.Address is
     (System'To_Address (N));
   --  MAKEINTRESOURCE: a small integer smuggled through a pointer.

   function Is_Initialized return Boolean is (Initialized);
   function Is_Open (W : Window_Id) return Boolean is
     (W /= No_Window and then Slots (W).Open);

   procedure Enqueue (E : Event);
   function Id_Of (H : HWND) return Window_Id;
   function To_Physical_Key (VK : WPARAM; L : LPARAM) return Key;
   function Current_Mods return Modifiers;
   function Wnd_Proc (H : HWND; Msg : UINT; W : WPARAM; L : LPARAM) return LRESULT
     with Convention => Stdcall;
   procedure Pump;
   procedure Reset_State;

   function Mouse_Delta (Current, Previous : Pixels) return Pixels
     renames Portal.Input_Math.Mouse_Delta;

   procedure Apply_Cursor (Window : Window_Id);
   procedure Refresh_Cursor;

   procedure Ensure_Presentation_Data (Required : Positive);

   procedure Enqueue (E : Event) is
   begin
      Portal.Event_Queue.Push (Pending, E);
   end Enqueue;

   function Id_Of (H : HWND) return Window_Id is
   begin
      for W in Valid_Window_Id loop
         if Slots (W).Open and then Slots (W).Handle = H then
            return W;
         end if;
      end loop;
      return No_Window;
   end Id_Of;

   ---------------------------------------------------------------------
   --  Virtual key -> Key (winuser.h VK_* values)
   ---------------------------------------------------------------------

   function To_Physical_Key
     (VK : WPARAM; L : LPARAM) return Key is
     (Portal.Desktop_Input.To_Physical_Key
        (Portal.Desktop_Input.Native_Word (VK),
         Portal.Desktop_Input.Native_Word (L)));

   function Current_Mods return Modifiers is
     (Portal.Desktop_Input.Win32_Modifiers (Keys_Down));

   ---------------------------------------------------------------------
   --  WndProc
   ---------------------------------------------------------------------

   function Lo (L : LPARAM) return Pixels is
     (Portal.Desktop_Input.Lo (Portal.Desktop_Input.Native_Word (L)));
   function Hi (L : LPARAM) return Pixels is
     (Portal.Desktop_Input.Hi (Portal.Desktop_Input.Native_Word (L)));

   procedure Apply_Cursor (Window : Window_Id) is
      C : HCURSOR := System.Null_Address;

      Id : constant Integer :=
        (case Slots (Window).Shape is
           when Arrow       => IDC_ARROW,
           when I_Beam      => IDC_IBEAM,
           when Crosshair   => IDC_CROSS,
           when Hand        => IDC_HAND,
           when Resize_EW   => IDC_SIZEWE,
           when Resize_NS   => IDC_SIZENS,
           when Resize_NWSE => IDC_SIZENWSE,
           when Resize_NESW => IDC_SIZENESW,
           when Not_Allowed => IDC_NO,
           when Busy        => IDC_WAIT);
   begin
      if Cursor_Visible then
         C := LoadCursorA
           (System.Null_Address, To_Address (Id));

         if C = System.Null_Address then
            C := LoadCursorA
              (System.Null_Address, To_Address (IDC_ARROW));
         end if;
      end if;

      if SetCursor (C) = System.Null_Address then
         null;
      end if;
   end Apply_Cursor;

   procedure Refresh_Cursor is
      P  : aliased Win_Point;
      R  : aliased Win_Rect;
      H  : HWND;
      Id : Window_Id;
   begin
      if GetCursorPos (P'Access) = 0 then
         return;
      end if;

      H := Native_Window_From_Point ((P.X, P.Y));
      Id := Id_Of (H);

      if Id = No_Window then
         return;
      end if;

      if ScreenToClient (H, P'Access) = 0 then
         return;
      end if;

      if GetClientRect (H, R'Access) = 0 then
         return;
      end if;

      if P.X >= R.Left and then P.X < R.Right
        and then P.Y >= R.Top and then P.Y < R.Bottom
      then
         Apply_Cursor (Id);
      end if;
   end Refresh_Cursor;

   function Wnd_Proc (H : HWND; Msg : UINT; W : WPARAM; L : LPARAM) return LRESULT is
      Id : constant Window_Id := Id_Of (H);
      T  : constant Ticks := Now;
   begin
      if Id = No_Window then
         return DefWindowProcA (H, Msg, W, L);
      end if;

      case Msg is
         when WM_CLOSE =>
            Enqueue ((Kind => Window_Close, Time => T, Window => Id));
            return 0;

         when WM_SIZE =>
            --  SIZE_MINIMIZED = 1.
            --  Preserve the last usable framebuffer dimensions.
            if W = 1 then
               Slots (Id).Have_Mouse := False;
               return 0;
            end if;

            declare
               R : aliased Win_Rect;
            begin
               if GetClientRect (H, R'Access) /= 0
                 and then R.Right > 0
                 and then R.Bottom > 0
                 and then R.Right <= long (Extent'Last)
                 and then R.Bottom <= long (Extent'Last)
               then
                  declare
                     S : constant Bedrock.Screen.Size :=
                       (Extent (R.Right), Extent (R.Bottom));
                  begin
                     if S /= Slots (Id).Size then
                        Slots (Id).Size := S;
                        Slots (Id).Have_Mouse := False;

                        Enqueue
                          ((Kind => Window_Resized,
                            Time => T,
                            Window => Id,
                            Size => S));
                     end if;
                  end;
               end if;
            end;

            return 0;

         when WM_PAINT =>
            Enqueue ((Kind => Window_Expose, Time => T, Window => Id));
            return DefWindowProcA (H, Msg, W, L);

         when WM_SETFOCUS =>
            Slots (Id).Have_Mouse := False;
            Enqueue
              ((Kind => Window_Focus_In, Time => T, Window => Id));
            return 0;

         when WM_KILLFOCUS =>
            Keys_Down := [others => False];
            Buttons   := [others => False];
            Slots (Id).Have_Mouse := False;
            Enqueue
              ((Kind => Window_Focus_Out, Time => T, Window => Id));
            return 0;

         when WM_KEYDOWN | WM_SYSKEYDOWN
            | WM_KEYUP | WM_SYSKEYUP =>
            declare
               K : constant Key := To_Physical_Key (W, L);

               Down : constant Boolean :=
                 Msg in WM_KEYDOWN | WM_SYSKEYDOWN;

               Repeat : constant Boolean :=
                 Down and then (L and 16#40000000#) /= 0;
            begin
               if K /= Key_Unknown then
                  Keys_Down (K) := Down;
               end if;

               if Down then
                  Enqueue
                    ((Kind => Key_Down,
                      Time => T,
                      Window => Id,
                      Key => K,
                      Mods => Current_Mods,
                      Repeat => Repeat));
               else
                  Enqueue
                    ((Kind => Key_Up,
                      Time => T,
                      Window => Id,
                      Key => K,
                      Mods => Current_Mods,
                      Repeat => False));
               end if;
            end;

            return 0;

         when WM_CHAR =>
            if Text_Enabled (Id) and then W in 16#20# .. 16#7E# then
               Enqueue
                 ((Kind => Text_Input, Time => T, Window => Id,
                   Text => [Character'Val (W), ' ', ' ', ' '],
                   Length => 1));
            end if;
            return 0;

         when WM_MOUSEMOVE =>
            declare
               X : constant Pixels := Lo (L);
               Y : constant Pixels := Hi (L);

               DX, DY : Pixels := 0;

               Track : aliased TRACK_MOUSE_EVENT :=
                 (Size => DWORD (TRACK_MOUSE_EVENT'Object_Size / 8),
                  Flags => TME_LEAVE,
                  Window => H,
                  Hover_Time => 0);
            begin
               if not Slots (Id).Mouse_Tracked then
                  if TrackMouseEvent (Track'Access) /= 0 then
                     Slots (Id).Mouse_Tracked := True;
                     Slots (Id).Have_Mouse := False;

                     Enqueue
                       ((Kind => Mouse_Enter, Time => T, Window => Id));
                  end if;
               end if;

               if Slots (Id).Have_Mouse then
                  DX := Mouse_Delta (X, Slots (Id).Last_X);
                  DY := Mouse_Delta (Y, Slots (Id).Last_Y);
               end if;

               Slots (Id).Last_X := X;
               Slots (Id).Last_Y := Y;
               Slots (Id).Have_Mouse := True;

               Enqueue
                 ((Kind => Mouse_Move, Time => T, Window => Id,
                   At_Pos => (X, Y), Delta_X => DX, Delta_Y => DY,
                   Held => Buttons));
            end;
            return 0;

         when WM_MOUSELEAVE =>
            Slots (Id).Have_Mouse := False;
            Slots (Id).Mouse_Tracked := False;

            Enqueue
              ((Kind => Mouse_Leave, Time => T, Window => Id));
            return 0;

         when WM_LBUTTONDOWN | WM_RBUTTONDOWN | WM_MBUTTONDOWN
            | WM_XBUTTONDOWN | WM_LBUTTONUP | WM_RBUTTONUP
            | WM_MBUTTONUP | WM_XBUTTONUP =>
            declare
               Down : constant Boolean :=
                 Msg in WM_LBUTTONDOWN | WM_RBUTTONDOWN
                   | WM_MBUTTONDOWN | WM_XBUTTONDOWN;

               B : constant Mouse_Button :=
                 Portal.Desktop_Input.Win32_Button
                    (Portal.Desktop_Input.Native_Word (Msg),
                     Portal.Desktop_Input.Native_Word (W));

               P : constant Point := (Lo (L), Hi (L));
            begin
               Buttons (B) := Down;

               if Down then
                  Enqueue
                    ((Kind => Mouse_Down, Time => T, Window => Id,
                      Button => B, Where => P, Clicks => 1));
               else
                  Enqueue
                    ((Kind => Mouse_Up, Time => T, Window => Id,
                      Button => B, Where => P, Clicks => 1));
               end if;
            end;
            return 0;

         when WM_MOUSEWHEEL =>
            Enqueue
              ((Kind => Mouse_Wheel, Time => T, Window => Id,
                Wheel_X => 0,
                Wheel_Y => Portal.Desktop_Input.Win32_Wheel
                  (Portal.Desktop_Input.Native_Word (W)),
                Wheel_At => (Lo (L), Hi (L))));
            return 0;

         when WM_SETCURSOR =>
            if (L and 16#FFFF#) = HTCLIENT then
               Apply_Cursor (Id);
               return 1;
            end if;

            return DefWindowProcA (H, Msg, W, L);

         when WM_DESTROY =>
            return 0;

         when others =>
            return DefWindowProcA (H, Msg, W, L);
      end case;
   end Wnd_Proc;

   procedure Pump is
      M : aliased MSG;
   begin
      --  Avoid draining native messages into a full event queue.
      while Portal.Event_Queue.Count (Pending) <= Portal.Event_Queue.Capacity - 2
        and then PeekMessageA
          (M'Access, System.Null_Address, 0, 0, PM_REMOVE) /= 0
      loop
         if TranslateMessage (M'Access) = 0 then
            null;
         end if;

         if DispatchMessageA (M'Access) = 0 then
            null;
         end if;
      end loop;
   end Pump;

   ---------------------------------------------------------------------
   --  Lifetime
   ---------------------------------------------------------------------

   procedure Reset_State is
   begin
      Portal.Event_Queue.Reset (Pending);
      Keys_Down      := [others => False];
      Buttons        := [others => False];
      Text_Enabled   := [others => False];
      Portal.Local_Clipboard.Reset (Clipboard);
      Cursor_Visible := True;
   end Reset_State;

   procedure Ensure_Presentation_Data (Required : Positive) is
   begin
      if Presentation_Data = null
        or else Presentation_Data'Length < Required
      then
         Free_Presentation_Data (Presentation_Data);

         Presentation_Data :=
           new Byte_Array (0 .. Required - 1);
      end if;
   end Ensure_Presentation_Data;

   procedure Initialize (Success : out Boolean) is
      WC : aliased WNDCLASSEXA;
   begin
      Instance := GetModuleHandleA (System.Null_Address);
      Start := GetTickCount64;
      WC := (Size => WNDCLASSEXA'Size / 8,
             Style => CS_OWNDC + CS_HREDRAW + CS_VREDRAW,
             Proc => Wnd_Proc'Access,
             Instance => Instance,
             Cursor => LoadCursorA (System.Null_Address, To_Address (IDC_ARROW)),
             Class_Name => Class_Name'Address,
             others => <>);
      Success := RegisterClassExA (WC'Access) /= 0;
      Initialized := Success;
   end Initialize;

   procedure Finalize is
   begin
      Free_Presentation_Data (Presentation_Data);
      Set_Cursor_Visible (True);
      --  Destroy all remaining windows.
      for W in Valid_Window_Id loop
         if Slots (W).Open then
            Destroy_Window (W);
         end if;
      end loop;

      --  Release the registered window class.
      if UnregisterClassA (Class_Name'Address, Instance) = 0 then
         null;
      end if;

      Reset_State;

      Instance    := System.Null_Address;
      Initialized := False;
   end Finalize;

   ---------------------------------------------------------------------
   --  Windows
   ---------------------------------------------------------------------

   procedure Create_Window
     (Title  : String;
      Size   : Bedrock.Screen.Size;
      Flags  : Window_Flags;
      Window : out Window_Id)
   is
      Style : DWORD := (if Flags.Borderless then WS_POPUP else WS_OVERLAPPEDWINDOW);
      R     : aliased Win_Rect := (0, 0, long (Size.Width), long (Size.Height));
      T     : constant String := Title & ASCII.NUL;
      H     : HWND;
   begin
      Window := No_Window;
      if not Flags.Resizable then
         Style := Style and not DWORD (WS_THICKFRAME + WS_MAXIMIZEBOX);
      end if;
      if not Flags.Hidden then
         Style := Style or WS_VISIBLE;
      end if;
      if AdjustWindowRect (R'Access, Style, 0) = 0 then
         return;
      end if;
      for W in Valid_Window_Id loop
         if not Slots (W).Open then
            H := CreateWindowExA
              (0, Class_Name'Address, T'Address, Style,
               CW_USEDEFAULT, CW_USEDEFAULT,
               int (R.Right - R.Left), int (R.Bottom - R.Top),
               System.Null_Address, System.Null_Address, Instance, System.Null_Address);
            if H = System.Null_Address then
               return;
            end if;
            Slots (W) :=
              (Open   => True,
               Handle => H,
               Size   => Size,
               Style  => Style,
               others => <>);
            Window := W;
            return;
         end if;
      end loop;
   end Create_Window;

   procedure Destroy_Window (Window : Window_Id) is
   begin
      if DestroyWindow (Slots (Window).Handle) = 0 then
         null;
      end if;

      Slots (Window).Open   := False;
      Slots (Window).Handle := System.Null_Address;

      Text_Enabled (Window) := False;

      Slots (Window).Have_Mouse    := False;
      Slots (Window).Mouse_Tracked := False;
      Slots (Window).Last_X        := 0;
      Slots (Window).Last_Y        := 0;
      Slots (Window).Shape := Arrow;
      Slots (Window).Style := WS_OVERLAPPEDWINDOW;
   end Destroy_Window;

   procedure Set_Title (Window : Window_Id; Title : String) is
      T : constant String := Title & ASCII.NUL;
   begin
      if SetWindowTextA (Slots (Window).Handle, T'Address) = 0 then
         null;
      end if;
   end Set_Title;

   procedure Set_Size
     (Window : Window_Id; Size : Bedrock.Screen.Size)
   is
      R : aliased Win_Rect :=
        (0, 0, long (Size.Width), long (Size.Height));
   begin
      if Size.Width = 0 or else Size.Height = 0 then
         return;
      end if;

      if AdjustWindowRect
        (R'Access, Slots (Window).Style, 0) = 0
      then
         return;
      end if;

      if SetWindowPos
        (Slots (Window).Handle,
         System.Null_Address,
         0, 0,
         int (R.Right - R.Left),
         int (R.Bottom - R.Top),
         16#0002# + 16#0004#) = 0
      then
         null;
      end if;
   end Set_Size;

   function Get_Size (Window : Window_Id) return Bedrock.Screen.Size is (Slots (Window).Size);

   procedure Show (Window : Window_Id) is
   begin
      if ShowWindow (Slots (Window).Handle, SW_SHOW) = 0 then
         null;
      end if;
   end Show;

   procedure Hide (Window : Window_Id) is
   begin
      Slots (Window).Have_Mouse := False;

      if ShowWindow (Slots (Window).Handle, SW_HIDE) = 0 then
         null;
      end if;
   end Hide;

   function Scale (Window : Window_Id) return Positive is
      Dpi : constant UINT :=
        GetDpiForWindow (Slots (Window).Handle);
   begin
      return Portal.Dpi_Math.Win32_Scale (Portal.Dpi_Math.Native_Dpi (Dpi));
   end Scale;

   ---------------------------------------------------------------------
   --  Present: RGBA -> BGRX top-down DIB, StretchDIBits 1:1
   ---------------------------------------------------------------------

   procedure Present (Window : Window_Id; Frame : Buffer) is
      W : constant Natural := Natural (Width (Frame));
      H : constant Natural := Natural (Height (Frame));

      Required : constant Long_Long_Integer :=
        Portal.Pixel_Conversion.Required_Bytes (Width (Frame), Height (Frame));

      Info : aliased constant BITMAPINFO :=
        (Header =>
           (Size   => DWORD (BITMAPINFOHEADER'Size / 8),
            Width  => long (W),
            Height => -long (H),
            others => <>),
         Colors => 0);

      DC : HDC;
   begin
      if not Portal.Pixel_Conversion.Valid_Byte_Count (Required) then
         return;
      end if;

      Ensure_Presentation_Data (Positive (Required));

      Portal.Pixel_Conversion.Convert (Frame, Presentation_Data.all);

      DC := GetDC (Slots (Window).Handle);

      if DC = System.Null_Address then
         return;
      end if;

      if StretchDIBits
        (DC, 0, 0, int (W), int (H),
         0, 0, int (W), int (H),
         Presentation_Data.all'Address,
         Info'Access, DIB_RGB_COLORS, SRCCOPY) = 0
      then
         null;
      end if;

      if ReleaseDC (Slots (Window).Handle, DC) = 0 then
         null;
      end if;
   end Present;

   ---------------------------------------------------------------------
   --  Events
   ---------------------------------------------------------------------

   procedure Poll (E : out Event) is
   begin
      Pump;
      if not Portal.Event_Queue.Is_Empty (Pending) then
         Portal.Event_Queue.Pop (Pending, E);
      else
         E := No_Event;
      end if;
   end Poll;

   procedure Wait (E : out Event; Timeout_Ms : Natural) is
      Deadline : constant Ticks := Now + Ticks (Timeout_Ms);
   begin
      loop
         Poll (E);
         exit when E.Kind /= None or else Now >= Deadline;
         Sleep (1);
      end loop;
   end Wait;

   procedure Push (E : Event) is
   begin
      Enqueue (E);
   end Push;

   ---------------------------------------------------------------------
   --  Polled state
   ---------------------------------------------------------------------

   function Is_Key_Down (K : Key) return Boolean is (Keys_Down (K));
   function Current_Modifiers return Modifiers is (Current_Mods);

   function Mouse_Position (Window : Window_Id) return Point is
      P : aliased Win_Point;
   begin
      if GetCursorPos (P'Access) /= 0
        and then ScreenToClient (Slots (Window).Handle, P'Access) /= 0
      then
         return (Pixels (P.X), Pixels (P.Y));
      end if;
      return (0, 0);
   end Mouse_Position;

   function Mouse_Buttons return Button_State is (Buttons);

   function Gamepad (Id : Valid_Gamepad_Id) return Gamepad_State is
     ((Connected => False, others => <>));
   --  Milestone: XInputGetState.

   procedure Set_Text_Input (Window : Window_Id; Enabled : Boolean) is
   begin
      Text_Enabled (Window) := Enabled;
   end Set_Text_Input;

   procedure Set_Cursor
     (Window : Window_Id; Shape : Cursor_Shape)
   is
   begin
      if not Is_Open (Window) then
         return;
      end if;

      Slots (Window).Shape := Shape;

      Refresh_Cursor;
   end Set_Cursor;

   procedure Set_Cursor_Visible (Visible : Boolean) is
   begin
      if Cursor_Visible = Visible then
         return;
      end if;

      Cursor_Visible := Visible;

      if Initialized then
         Refresh_Cursor;
      end if;
   end Set_Cursor_Visible;

   procedure Get_Clipboard (Text : out String; Last : out Natural) is
   begin
      Portal.Local_Clipboard.Read (Clipboard, Text, Last);
   end Get_Clipboard;

   procedure Set_Clipboard (Text : String) is
   begin
      Portal.Local_Clipboard.Put (Clipboard, Text);
   end Set_Clipboard;

   function Now return Ticks is
     (if Initialized then Ticks (GetTickCount64 - Start) else 0);

   procedure Sleep (Ms : Natural) is
   begin
      Win_Sleep (DWORD (Ms));
   end Sleep;

end Portal.Backend;
