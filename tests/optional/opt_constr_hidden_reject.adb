--  The subtype mark of a component is hidden by a discriminant or another
--  component of the record type (RM 8.3(15,16)): same errors as for a subtype
--  that does not include null

procedure Opt_Constr_Hidden_Reject is
   type R0 (N : Integer) is record
      X : null or N range 1 .. 5;
   end record;
   subtype O is null or Integer;
   subtype V is Integer;
   type R1 (O : Integer) is record
      X : O range 1 .. 5;
   end record;
   type R2 (V : Integer) is record
      X : null or V range 1 .. 5;
   end record;
   type R3 is record
      O : Integer;
      X : O range 1 .. 5;
   end record;
   type R4 is record
      O : not null Opt_Constr_Hidden_Reject.O range 1 .. 5;
      X : not null O range 1 .. 5;
   end record;
   type R5 is record
      V : Integer;
      X : null or V;
   end record;
   type R6 is tagged record
      O : Integer;
   end record;
   type R7 is new R6 with record
      X : O range 1 .. 5;
   end record;
   type R8 (D : Integer) is record
      O : Integer;
      case D is
         when 1 => X : O range 1 .. 5;
         when others => null;
      end case;
   end record;

   --  Not hidden

   type S1 is record
      X : O range 1 .. 5;
      O : Integer;
      Y : Opt_Constr_Hidden_Reject.O range 1 .. 5;
      Z : null or Opt_Constr_Hidden_Reject.V range 1 .. 5;
   end record;
   type S2 (D : Integer) is record
      case D is
         when 1 => O : Integer;
         when others => X : Integer;
      end case;
   end record;
begin
   null;
end Opt_Constr_Hidden_Reject;

--  TEST: error -gnatX0
--  EXPECT: opt_constr_hidden_reject.adb:7:19: error: subtype mark required in this context
--  EXPECT: opt_constr_hidden_reject.adb:7:19: error: found "N" declared at line 6
--  EXPECT: opt_constr_hidden_reject.adb:12:11: error: subtype mark required in this context
--  EXPECT: opt_constr_hidden_reject.adb:12:11: error: found "O" declared at line 11
--  EXPECT: opt_constr_hidden_reject.adb:15:19: error: subtype mark required in this context
--  EXPECT: opt_constr_hidden_reject.adb:15:19: error: found "V" declared at line 14
--  EXPECT: opt_constr_hidden_reject.adb:19:11: error: component "O" cannot be used before end of record declaration
--  EXPECT: opt_constr_hidden_reject.adb:23:20: error: component "O" cannot be used before end of record declaration
--  EXPECT: opt_constr_hidden_reject.adb:27:19: error: component "V" cannot be used before end of record declaration
--  EXPECT: opt_constr_hidden_reject.adb:33:11: error: subtype mark required in this context
--  EXPECT: opt_constr_hidden_reject.adb:33:11: error: found "O" declared at line 30
--  EXPECT: opt_constr_hidden_reject.adb:38:24: error: component "O" cannot be used before end of record declaration
--  ERRORS: 12
