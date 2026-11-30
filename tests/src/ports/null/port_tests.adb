package body Port_Tests is
   procedure Register
     (T : in out Base_Tests.Base_Test; Selection : String)
   is
      pragma Unreferenced (T);
   begin
      if Selection = "unsupported-format" then
         raise Program_Error with "Unsupported-format suite requires X11";
      end if;
      --  No additional native tests for this port yet.
   end Register;
end Port_Tests;
