with AUnit;
with AUnit.Test_Cases;

package Base_Tests is
   type Base_Test is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Base_Test);
   overriding function Name (T : Base_Test) return AUnit.Message_String;
end Base_Tests;
