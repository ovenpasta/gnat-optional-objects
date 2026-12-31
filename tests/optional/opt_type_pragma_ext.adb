--  Pragmas External and Convention_Identifier with the name of a convention,
--  which is also that of a type declared with a null inclusion

with Ada.Text_IO; use Ada.Text_IO;
with Opt_Type_Pragma_Ext_P; use Opt_Type_Pragma_Ext_P;
procedure Opt_Type_Pragma_Ext is
begin
   Qa (1);
   Qb (2);
   Put_Line (Boolean'Image (V = 3 and then W = null));
end Opt_Type_Pragma_Ext;

--  TEST: run -gnatX0 -gnata
--  WITH: support/opt_type_pragma_ext_p.ads support/opt_type_pragma_ext_p.adb
--  OUTPUT: Pa 1
--  OUTPUT: Pb 2
--  OUTPUT: TRUE
