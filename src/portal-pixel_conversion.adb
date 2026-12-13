package body Portal.Pixel_Conversion with SPARK_Mode is
   procedure Convert (Frame : Portal.Framebuffer.Buffer; Data : in out Byte_Array) is
      I : Natural := 0;
   begin
      for Y in 0 .. Frame.Height loop
         for X in 0 .. Frame.Width loop
            declare
               C : constant Color := Frame.Data (Y, X);
            begin
               Data (I)     := Byte (C.B);
               Data (I + 1) := Byte (C.G);
               Data (I + 2) := Byte (C.R);
               Data (I + 3) := 0;
               I := I + 4;
            end;
         end loop;
      end loop;
   end Convert;
end Portal.Pixel_Conversion;
