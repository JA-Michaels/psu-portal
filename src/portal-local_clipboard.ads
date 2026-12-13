package Portal.Local_Clipboard with SPARK_Mode is
   type Storage (Capacity : Positive) is private;
   procedure Put (C : in out Storage; Text : String)
     with Pre => Text'Length <= C.Capacity;
   procedure Read (C : Storage; Text : out String; Last : out Natural)
     with Pre => Text'Length <= C.Capacity;
   procedure Reset (C : in out Storage);
private
   type Storage (Capacity : Positive) is record
      Data : String (1 .. Capacity) := [others => ' '];
      Used : Natural := 0;
   end record;
end Portal.Local_Clipboard;
