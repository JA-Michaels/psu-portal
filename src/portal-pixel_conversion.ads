with Portal.Framebuffer;

package Portal.Pixel_Conversion with SPARK_Mode is
   type Byte is mod 2 ** 8;
   type Byte_Array is array (Natural range <>) of Byte with Pack;
   function Required_Bytes (W, H : Extent) return Long_Long_Integer is
     (Long_Long_Integer (W) * Long_Long_Integer (H) * 4);
   function Valid_Byte_Count (N : Long_Long_Integer) return Boolean is
     (N in 1 .. Long_Long_Integer (Natural'Last));
   procedure Convert (Frame : Portal.Framebuffer.Buffer; Data : in out Byte_Array)
     with Pre => Data'First = 0
       and then Required_Bytes (Portal.Framebuffer.Width (Frame),
                                Portal.Framebuffer.Height (Frame))
                  <= Long_Long_Integer (Data'Length);
end Portal.Pixel_Conversion;
