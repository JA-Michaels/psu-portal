with Portal.Input; use Portal.Input;

package Portal.Desktop_Input with SPARK_Mode is
   type Native_Word is mod 2 ** Standard'Address_Size;
   type X11_Mask is mod 2 ** 32;
   type Key_State is array (Key) of Boolean;
   function X11_Modifiers (State : X11_Mask) return Modifiers;
   function Win32_Modifiers (Keys_Down : Key_State) return Modifiers;
   function To_Physical_Key (VK, L : Native_Word) return Key;
   function Lo (L : Native_Word) return Pixels;
   function Hi (L : Native_Word) return Pixels;
   function X11_Button (Code : X11_Mask) return Mouse_Button;
   function X11_Wheel_X (Code : X11_Mask) return Pixels;
   function X11_Wheel_Y (Code : X11_Mask) return Pixels;
   function Win32_Button (Msg, W : Native_Word) return Mouse_Button;
   function Win32_Wheel (W : Native_Word) return Pixels;
end Portal.Desktop_Input;
