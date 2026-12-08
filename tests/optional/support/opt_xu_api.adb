package body Opt_Xu_Api is
   function Image (X : null or Rec) return String is
   begin
      if X = null then
         return "null";
      else
         return X.N'Image & " " & X.S;
      end if;
   end Image;

   procedure Bump (X : in out null or Rec) is
   begin
      if X /= null then
         X.N := X.N + 1;
      end if;
   end Bump;

   procedure Fill (X : out null or Rec; N : Integer) is
   begin
      X := Rec'(N, "fil");
   end Fill;

   function Name (I : Integer) return null or String is
   begin
      if I = 0 then
         return null;
      end if;
      return "n" & Integer'Image (I);
   end Name;

   procedure Set (X : out null or String; S : String) is
   begin
      X := S;
   end Set;

   function Same (X, Y : null or String) return Boolean is (X = Y);

   procedure Kill is
   begin
      Global := null;
   end Kill;

   procedure Show (X : Rec) is
      Copy : constant String := X.S;
   begin
      Kill;
      Names (1) := Copy;
   end Show;

   procedure Swap (X, Y : in out null or Arr) is
      T : null or Arr := X'Move;
   begin
      X := Y'Move;
      Y := T'Move;
   end Swap;

   function Take (X : in out null or Arr) return null or Arr is
   begin
      return X'Move;
   end Take;

   procedure Q (X : null or Opt_Xu_Inst.Pair; Y : out null or Opt_Xu_Inst.Pair)
   is
   begin
      Y := X;
      if Y /= null then
         Y.A := Y.A + 100;
      end if;
   end Q;

   function Sum (M : null or Mat) return Integer is
      S : Integer := 0;
   begin
      if M /= null then
         for I in 1 .. 2 loop
            for J in 1 .. 2 loop
               S := S + M (I, J);
            end loop;
         end loop;
      end if;
      return S;
   end Sum;

   function Var_Len (V : null or Var) return Integer is
     (if V = null then -1 else V.Len);
end Opt_Xu_Api;
