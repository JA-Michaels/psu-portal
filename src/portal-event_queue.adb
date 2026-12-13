package body Portal.Event_Queue with SPARK_Mode is
   function Count (Q : Queue) return Natural is (Q.Used);
   function Is_Empty (Q : Queue) return Boolean is (Q.Used = 0);

   procedure Push (Q : in out Queue; E : Event) is
   begin
      if Q.Used < Capacity then
         Q.Data ((Q.Head + Q.Used) mod Capacity + 1) := E;
         Q.Used := Q.Used + 1;
      end if;
   end Push;

   procedure Pop (Q : in out Queue; E : out Event) is
   begin
      E := Q.Data (Q.Head + 1);
      Q.Head := (Q.Head + 1) mod Capacity;
      Q.Used := Q.Used - 1;
   end Pop;

   procedure Reset (Q : in out Queue) is
   begin
      Q.Head := 0;
      Q.Used := 0;
   end Reset;
end Portal.Event_Queue;
