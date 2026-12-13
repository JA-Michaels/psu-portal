package Portal.Pixel_Format with SPARK_Mode is
   type Mask is mod 2 ** 64;
   function Supported
     (Depth, Bits_Per_Pixel, Byte_Order, Bytes_Per_Line : Integer;
      Red_Mask, Green_Mask, Blue_Mask : Mask) return Boolean is
     (Depth = 24 and then Bits_Per_Pixel = 32
      and then Byte_Order = 0 and then Bytes_Per_Line = 4
      and then Red_Mask = 16#FF0000#
      and then Green_Mask = 16#00FF00#
      and then Blue_Mask = 16#0000FF#);
end Portal.Pixel_Format;
