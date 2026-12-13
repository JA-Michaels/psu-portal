package body Portal.Input_Math with SPARK_Mode is
   function Mouse_Delta (Current, Previous : Pixels) return Pixels is
      Difference : constant Integer := Integer (Current) - Integer (Previous);
   begin
      return Pixels
        (Integer'Max
           (Integer (Pixels'First),
            Integer'Min (Integer (Pixels'Last), Difference)));
   end Mouse_Delta;
end Portal.Input_Math;
