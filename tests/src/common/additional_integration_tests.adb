with AUnit.Assertions; use AUnit.Assertions;
with AUnit.Test_Cases;
with Ada.Assertions;
with Portal.Backend; use Portal.Backend;
with Portal.Input; use Portal.Input;
with Ada.Environment_Variables;
with Bedrock.Colors; use Bedrock.Colors;
with Bedrock.Screen; use Bedrock.Screen;
with Portal.Framebuffer; use Portal.Framebuffer;

package body Additional_Integration_Tests is
   procedure Test_Clipboard_Boundaries
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Public_Contracts
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Null_Headless
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Clipboard_Boundaries
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      OK : Boolean;
      UTF8 : constant String := "A" & Character'Val (16#C3#) & Character'Val (16#A9#);
      Small : String (5 .. 6);
      Full : String (1 .. Max_Clipboard);
      Last : Natural;
      Empty : String (7 .. 6);
      Payload : constant String (1 .. Max_Clipboard) := [others => 'x'];
   begin
      Initialize (OK);
      Assert (OK, "Initialize");
      Set_Clipboard (UTF8);
      Get_Clipboard (Full, Last);
      Assert (Last = 3 and then Full (1 .. Last) = UTF8, "Local UTF8 bytes");
      Get_Clipboard (Small, Last);
      Assert (Last = 6 and Small = UTF8 (1 .. 2), "Byte truncation and index");
      Get_Clipboard (Empty, Last);
      Assert (Last = 6, "Empty destination index");
      Set_Clipboard (Payload);
      Get_Clipboard (Full, Last);
      Assert (Last = Max_Clipboard and Full = Payload, "Maximum clipboard");
      Set_Clipboard ("b");
      Get_Clipboard (Full, Last);
      Assert (Last = 1 and Full (1) = 'b', "Replacement");
      Set_Clipboard ("");
      Get_Clipboard (Small, Last);
      Assert (Last = 4, "Empty stored content");
      Finalize;
   exception
      when others =>
         if Is_Initialized then
            Finalize;
         end if;
         raise;
   end Test_Clipboard_Boundaries;

   procedure Test_Public_Contracts
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      OK : Boolean;
      E : Event;
      W : Window_Id;
      Rejected : Boolean := False;
   begin
      begin
         Poll (E);
      exception
         when Ada.Assertions.Assertion_Error =>
            Rejected := True;
      end;
      if not Rejected then
         Assert (False, "Poll returned " & Event_Kind'Image (E.Kind));
      end if;
      Initialize (OK);
      Assert (OK, "Initialize");
      Create_Window ("Contract Test", (20, 20), (Hidden => True, others => <>), W);
      Assert (W /= No_Window, "Create window");
      Destroy_Window (W);
      Rejected := False;
      begin
         Set_Title (W, "Invalid");
      exception
         when Ada.Assertions.Assertion_Error =>
            Rejected := True;
      end;
      Assert (Rejected, "Closed window must be rejected");
      Finalize;
   exception
      when others =>
         if Is_Initialized then
            Finalize;
         end if;
         raise;
   end Test_Public_Contracts;

   procedure Test_Null_Headless
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      OK : Boolean;
      W : Window_Id;
      E : Event;
      F : Buffer (2, 3);
   begin
      Initialize (OK);
      Assert (OK, "Null initialize");
      Create_Window ("Headless Test", (4, 3), (others => <>), W);
      Assert (W /= No_Window and then Is_Open (W), "Headless window");
      Assert (Get_Size (W) = (4, 3) and then Scale (W) = 100, "Null dimensions");
      Assert (Mouse_Position (W) = (0, 0), "Null pointer");
      Assert (not Gamepad (Valid_Gamepad_Id'First).Connected, "Null gamepad");
      Clear (F, (1, 2, 3, 255));
      Present (W, F);
      Assert (Get (F, (0, 0)) = (1, 2, 3, 255), "Present preserves frame");
      Poll (E);
      Assert (E.Kind = None, "Initial empty poll");
      Destroy_Window (W);
      Finalize;
   exception
      when others =>
         if Is_Initialized then
            Finalize;
         end if;
         raise;
   end Test_Null_Headless;

   procedure Register (T : in out Base_Tests.Base_Test) is
   begin
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Clipboard_Boundaries'Access, "IT-022: Clipboard Boundaries");
      AUnit.Test_Cases.Registration.Register_Routine
        (T, Test_Public_Contracts'Access, "IT-023: Public Contracts");
      if Ada.Environment_Variables.Value ("PORTAL_PORT", "null") = "null"
      then
         AUnit.Test_Cases.Registration.Register_Routine
           (T, Test_Null_Headless'Access, "IT-024: Null Headless");
      end if;
   end Register;
end Additional_Integration_Tests;
