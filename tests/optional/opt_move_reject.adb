--  Attribute Move (AI22-0164-3): legality rules, with legal neighbours. The
--  prefix must be a variable of an optional subtype (other composite
--  subtypes are not yet supported), not a component depending on a
--  discriminant of a mutable object, and the attribute must be the value
--  of an assignment context.

procedure Opt_Move_Reject is
   type Node is record
      Val  : Integer;
      Next : null or Node;
   end record;

   type Arr is array (Positive range <>) of Integer;
   type Kind is (A, B);

   type Var (K : Kind := A) is record
      case K is
         when A => Opt : null or Node;
         when B => null;
      end case;
   end record;

   C : constant null or Node := (Val => 1, Next => null);
   X, Y : null or Node;
   N    : Node := (Val => 2, Next => null);
   S    : Arr (1 .. 3) := (others => 0);
   I    : Integer := 0;
   V    : Var;
   VC   : Var (A);

   function F return null or Node is (null);

   procedure P_In (P : null or Node) is
   begin
      Y := P'Move;                              --  ERROR: mode in
   end P_In;

   procedure P_Out (P : out null or Node; Q : in out null or Node) is
   begin
      Y := P'Move;                              --  OK
      Y := Q.Next'Move;                         --  OK
   end P_Out;

   procedure Q (P : in out null or Node) is null;
   procedure R (P : null or Node) is null;

begin
   Y := C'Move;                                 --  ERROR: constant
   Y := C.Next'Move;                            --  ERROR: part of a constant
   Y := F'Move;                                 --  ERROR: function result
   Y := F.Next'Move;                            --  ERROR: part of a result
   N := N'Move;                                 --  ERROR: not yet supported
   S := S'Move;                                 --  ERROR: not yet supported
   I := I'Move;                                 --  ERROR: scalar
   Y := V.Opt'Move;                             --  ERROR: mutable object
   Y := VC.Opt'Move;                            --  OK: constrained
   if X'Move = null then                        --  ERROR: context
      null;
   end if;
   Q (X'Move);                                  --  ERROR: in out actual
   R (X'Move);                                  --  OK
   Y := X'Move.Next;                            --  ERROR: context
   Y := X'Move (1);                             --  ERROR: argument
   Y := X'Move;                                 --  OK
   Y := (if I = 0 then X'Move else null);       --  OK
   Y := Node'(Val => 1, Next => X'Move);        --  OK
   Y := (Val => 1, Next => (if I = 0 then X'Move else Y'Move));  --  OK
end Opt_Move_Reject;

--  TEST: error -gnatX0
--  ERRORS: 14
--  EXPECT: opt_move_reject.adb:35:12: error: prefix of attribute "Move" must be a variable
--  EXPECT: opt_move_reject.adb:48:09: error: prefix of attribute "Move" must be a variable
--  EXPECT: opt_move_reject.adb:49:10: error: prefix of attribute "Move" must be a variable
--  EXPECT: opt_move_reject.adb:50:09: error: prefix of attribute "Move" must be a variable
--  EXPECT: opt_move_reject.adb:51:10: error: prefix of attribute "Move" must be a variable
--  EXPECT: opt_move_reject.adb:52:10: error: attribute "Move" of an object that is not optional is not yet supported
--  EXPECT: opt_move_reject.adb:53:10: error: attribute "Move" of an object that is not optional is not yet supported
--  EXPECT: opt_move_reject.adb:54:09: error: prefix of attribute "Move" must be of an optional or composite subtype
--  EXPECT: opt_move_reject.adb:55:10: error: prefix of attribute "Move" is a component depending on a discriminant of a mutable object
--  EXPECT: opt_move_reject.adb:57:08: error: attribute "Move" must be the value of an assignment
--  EXPECT: opt_move_reject.adb:60:08: error: actual for "P" must be a variable
--  EXPECT: opt_move_reject.adb:62:10: error: attribute "Move" must be the value of an assignment
--  EXPECT: opt_move_reject.adb:63:17: error: unexpected argument for "Move" attribute
--  NOT-EXPECT: opt_move_reject.adb:40:
--  NOT-EXPECT: opt_move_reject.adb:41:
--  NOT-EXPECT: opt_move_reject.adb:56:
--  NOT-EXPECT: opt_move_reject.adb:61:
--  NOT-EXPECT: opt_move_reject.adb:64:
--  NOT-EXPECT: opt_move_reject.adb:65:
--  NOT-EXPECT: opt_move_reject.adb:66:
--  NOT-EXPECT: opt_move_reject.adb:67:
--  TEST: error -gnatX0 -gnatc
--  ERRORS: 14
