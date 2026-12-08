--  Support of opt_pin_inline.adb: inlined subprograms that release X while
--  their by-reference formal designates a part of its value.

package Opt_Pin_Inline_P is
   type Arr is array (1 .. 64) of Integer;
   type Rec is record
      F : Integer := 0;
      A : Arr := (others => 0);
      S : String (1 .. 8) := (others => 's');
   end record;
   X : null or Rec;

   function Kill return Integer;

   procedure Clobber (V : in out Rec);
   pragma Inline_Always (Clobber);

   procedure Clobber2 (V : in out Rec);
   pragma Inline (Clobber2);

   function Sum_After_Kill (A : Arr) return Integer is (Kill + A (1) + A (64))
     with Inline;

   function Upper_After_Kill (S : String) return String;
   pragma Inline (Upper_After_Kill);
end Opt_Pin_Inline_P;
