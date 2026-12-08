--  Optional objects used by subprograms compiled with the interference
--  check suppressed (see opt_pin_suppress.adb). The type is declared with
--  the check enabled: the support of the type (its release procedure, the
--  detach test of its Finalize) follows the state of the check where the
--  type is declared, the code that uses it follows its own state.

package Opt_Pin_Unchecked is
   type Tree is record
      Data        : Integer := 0;
      Left, Right : null or Tree;
   end record;

   X : null or Tree;

   procedure Insert (T : in out null or Tree; D : Integer);
   function Sum (T : null or Tree) return Integer;
end Opt_Pin_Unchecked;
