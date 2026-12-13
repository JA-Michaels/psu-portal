package Portal.Dpi_Math with SPARK_Mode is
   type Native_Dpi is mod 2 ** 32;
   function X11_Scale (Dpi : Long_Float) return Positive is
     (if Dpi >= 48.0 and then Dpi <= 768.0
      then Positive (Dpi * 100.0 / 96.0) else 100);
   function Win32_Scale (Dpi : Native_Dpi) return Positive is
     (if Dpi = 0 then 100 else Positive'Max (1, Positive (Dpi) * 100 / 96));
end Portal.Dpi_Math;
