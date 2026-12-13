with Portal.Input; use Portal.Input;

package Portal.Event_Queue with SPARK_Mode is
   Capacity : constant := 256;
   type Queue is private;
   function Count (Q : Queue) return Natural;
   function Is_Empty (Q : Queue) return Boolean;
   procedure Push (Q : in out Queue; E : Event);
   procedure Pop (Q : in out Queue; E : out Event)
     with Pre => not Is_Empty (Q);
   procedure Reset (Q : in out Queue);
private
   type Event_Array is array (1 .. Capacity) of Event;
   type Queue is record
      Data : Event_Array := [others => No_Event];
      Head : Natural range 0 .. Capacity - 1 := 0;
      Used : Natural range 0 .. Capacity := 0;
   end record;
end Portal.Event_Queue;
