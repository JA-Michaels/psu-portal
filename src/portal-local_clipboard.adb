package body Portal.Local_Clipboard with SPARK_Mode is
   procedure Put (C : in out Storage; Text : String) is
   begin
      C.Data (1 .. Text'Length) := Text;
      C.Used := Text'Length;
   end Put;

   procedure Read (C : Storage; Text : out String; Last : out Natural) is
      N : constant Natural := Natural'Min (Text'Length, C.Used);
   begin
      --  Only the prefix through Last is defined by the public contract.
      Text := [others => ' '];
      Text (Text'First .. Text'First + N - 1) := C.Data (1 .. N);
      Last := Text'First + N - 1;
   end Read;

   procedure Reset (C : in out Storage) is
   begin
      C.Used := 0;
   end Reset;
end Portal.Local_Clipboard;
