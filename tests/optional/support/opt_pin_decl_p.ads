--  Support of opt_pin_decl_exceptions.adb: functions that raise when
--  called with a part of X.

package Opt_Pin_Decl_P is
   type Arr is array (1 .. 8) of Integer;
   type Rec is record
      F : Integer := 0;
      A : Arr := (others => 0);
   end record;
   X : null or Rec := (F => 1, A => (others => 1));
   function Boom (V : Rec) return Integer;   --  raises
   function Boom2 (V : Arr) return Integer;   --  raises
end Opt_Pin_Decl_P;
