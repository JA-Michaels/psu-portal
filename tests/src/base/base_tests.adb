with Remaining_Component_Tests;
with Core_Component_Tests;
with Additional_Integration_Tests;
with Ada.Environment_Variables;
with Common_Unit_Tests;
with Common_Integration_Tests;
with Port_Tests;

package body Base_Tests is
   overriding procedure Register_Tests (T : in out Base_Test) is
      Selection : constant String :=
        Ada.Environment_Variables.Value ("PORTAL_TEST_SUITE", "all");
   begin
      if Selection /= "all"
        and then Selection /= "unit"
        and then Selection /= "integration"
        and then Selection /= "unsupported-format"
      then
         raise Program_Error with "Unknown test suite: " & Selection;
      end if;

      if Selection = "all" or else Selection = "unit" then
         Common_Unit_Tests.Register (T);
         Core_Component_Tests.Register (T);
         Remaining_Component_Tests.Register (T);
      end if;

      if Selection = "all" or else Selection = "integration" then
         Common_Integration_Tests.Register (T);
         Additional_Integration_Tests.Register (T);
      end if;

      Port_Tests.Register (T, Selection);
   end Register_Tests;

   overriding function Name (T : Base_Test) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Ada PAL");
   end Name;
end Base_Tests;
