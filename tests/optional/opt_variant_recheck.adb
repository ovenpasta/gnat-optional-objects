--  A component that depends on a discriminant of a mutable object, with
--  optional parts, used in a construct with a call that changes the
--  discriminant (F_D, F_P) or releases a part of the name (F_A). The checks
--  of the name were made in the actions of the construct, before the call,
--  and the component was then read, copied or released in the storage of
--  another variant (RM 3.7.2(4)): the bits of N (16#DEAD_BEEF_00#) as a
--  pointer, invalid reads and an invalid free with the check on. Expected:
--  Constraint_Error (discriminant check failed or access check failed) made
--  again where the component is used, or Program_Error (the block is
--  pinned), or no exception when the read is sequenced before the call.
with Ada.Command_Line;
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Exceptions;
procedure Opt_Variant_Recheck is
   type Leaf is record
      K : Integer := 0;
      S : String (1 .. 4) := "leaf";
   end record;
   subtype OLeaf is null or Leaf;
   type Kind is (KA, KB, KC);
   type VRec (D : Kind := KA) is record
      K : Integer := 0;
      case D is
         when KA => Ov : OLeaf;
         when KB => N : Long_Long_Integer := 7;
         when KC => null;
      end case;
   end record;
   type Node is record
      K : Integer := 0;
      L : OLeaf;
      Left : null or Node;
   end record;
   type Holder is record
      R : VRec;
      T : null or Node;
   end record;
   type Wrap is record
      A, B : Integer := 0;
      C : OLeaf;
   end record;
   type IArr is array (1 .. 2) of Integer;
   G  : null or Holder;
   GR : VRec;
   X  : null or Node;
   R2 : VRec;
   A  : IArr;
   I  : Integer := 0;
   B  : Boolean;
   LL : Leaf;
   W  : Wrap;
   Str : String (1 .. 6);
   procedure Reset is
   begin
      G := Holder'(R => (D => KA, K => 1, Ov => Leaf'(K => 5, S => "abcd")),
                   T => Node'(K => 1, L => null, Left => Node'(K => 2, L => Leaf'(K => 6, S => "efgh"), Left => null)));
      GR := (D => KA, K => 1, Ov => Leaf'(K => 5, S => "abcd"));
   end Reset;
   function F_D return Integer is
   begin
      G.R := (D => KB, K => 0, N => 16#DEAD_BEEF_00#);
      return 1;
   end F_D;
   function F_P return Integer is
   begin
      GR := (D => KB, K => 0, N => 16#DEAD_BEEF_00#);
      return 1;
   end F_P;
   function F_A return Integer is
   begin
      G.T := G.T.Left;
      return 1;
   end F_A;
   function Leaf_K (L : OLeaf) return Integer is (if L = null then -1 else L.K);
   function Two (A : Integer; L : OLeaf) return Integer is (A + Leaf_K (L));
   function Two2 (L : OLeaf; A : Integer) return Integer is (A + Leaf_K (L));
   procedure P2 (A : Integer; L : OLeaf) is
   begin
      I := A + Leaf_K (L);
   end P2;
   function Img2 (I : Integer) return String is ((1 .. 2 => Character'Val (48 + I mod 10)));
   function Ret_dG return Integer is
   begin
      return F_D + G.R.Ov.K;
   end Ret_dG;
   function Ret_dP return Integer is
   begin
      return F_P + GR.Ov.K;
   end Ret_dP;
   function Ret_aG return Integer is
   begin
      return F_A + G.T.Left.L.K;
   end Ret_aG;
   procedure T_agg_rec_dG is
   begin
      Reset;
      R2 := VRec'(D => KA, K => F_D, Ov => G.R.Ov);
      Put_Line ("T_agg_rec_dG: no exception");
   exception
      when E : others => Put_Line ("T_agg_rec_dG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_rec_dG;
   procedure T_agg_rec_dP is
   begin
      Reset;
      R2 := VRec'(D => KA, K => F_P, Ov => GR.Ov);
      Put_Line ("T_agg_rec_dP: no exception");
   exception
      when E : others => Put_Line ("T_agg_rec_dP: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_rec_dP;
   procedure T_agg_rec_aG is
   begin
      Reset;
      R2 := VRec'(D => KA, K => F_A, Ov => G.T.Left.L);
      Put_Line ("T_agg_rec_aG: no exception");
   exception
      when E : others => Put_Line ("T_agg_rec_aG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_rec_aG;
   procedure T_agg_alloc_dG is
   begin
      Reset;
      X := Node'(K => F_D, L => G.R.Ov, Left => null);
      Put_Line ("T_agg_alloc_dG: no exception");
   exception
      when E : others => Put_Line ("T_agg_alloc_dG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_alloc_dG;
   procedure T_agg_alloc_dP is
   begin
      Reset;
      X := Node'(K => F_P, L => GR.Ov, Left => null);
      Put_Line ("T_agg_alloc_dP: no exception");
   exception
      when E : others => Put_Line ("T_agg_alloc_dP: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_alloc_dP;
   procedure T_agg_alloc_aG is
   begin
      Reset;
      X := Node'(K => F_A, L => G.T.Left.L, Left => null);
      Put_Line ("T_agg_alloc_aG: no exception");
   exception
      when E : others => Put_Line ("T_agg_alloc_aG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_alloc_aG;
   procedure T_agg_arr_dG is
   begin
      Reset;
      A := (1 => F_D, 2 => G.R.Ov.K);
      Put_Line ("T_agg_arr_dG: no exception");
   exception
      when E : others => Put_Line ("T_agg_arr_dG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_arr_dG;
   procedure T_agg_arr_dP is
   begin
      Reset;
      A := (1 => F_P, 2 => GR.Ov.K);
      Put_Line ("T_agg_arr_dP: no exception");
   exception
      when E : others => Put_Line ("T_agg_arr_dP: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_arr_dP;
   procedure T_agg_arr_aG is
   begin
      Reset;
      A := (1 => F_A, 2 => G.T.Left.L.K);
      Put_Line ("T_agg_arr_aG: no exception");
   exception
      when E : others => Put_Line ("T_agg_arr_aG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_arr_aG;
   procedure T_bin_deref_dG is
   begin
      Reset;
      I := F_D + G.R.Ov.K;
      Put_Line ("T_bin_deref_dG: no exception");
   exception
      when E : others => Put_Line ("T_bin_deref_dG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_bin_deref_dG;
   procedure T_bin_deref_dP is
   begin
      Reset;
      I := F_P + GR.Ov.K;
      Put_Line ("T_bin_deref_dP: no exception");
   exception
      when E : others => Put_Line ("T_bin_deref_dP: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_bin_deref_dP;
   procedure T_bin_deref_aG is
   begin
      Reset;
      I := F_A + G.T.Left.L.K;
      Put_Line ("T_bin_deref_aG: no exception");
   exception
      when E : others => Put_Line ("T_bin_deref_aG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_bin_deref_aG;
   procedure T_target_dG is
   begin
      Reset;
      G.R.Ov := Leaf'(K => F_D, S => "zzzz");
      Put_Line ("T_target_dG: no exception");
   exception
      when E : others => Put_Line ("T_target_dG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_target_dG;
   procedure T_target_dP is
   begin
      Reset;
      GR.Ov := Leaf'(K => F_P, S => "zzzz");
      Put_Line ("T_target_dP: no exception");
   exception
      when E : others => Put_Line ("T_target_dP: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_target_dP;
   procedure T_target_aG is
   begin
      Reset;
      G.T.Left.L := Leaf'(K => F_A, S => "zzzz");
      Put_Line ("T_target_aG: no exception");
   exception
      when E : others => Put_Line ("T_target_aG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_target_aG;
   procedure T_target_c_dG is
   begin
      Reset;
      G.R.Ov.K := F_D;
      Put_Line ("T_target_c_dG: no exception");
   exception
      when E : others => Put_Line ("T_target_c_dG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_target_c_dG;
   procedure T_target_c_dP is
   begin
      Reset;
      GR.Ov.K := F_P;
      Put_Line ("T_target_c_dP: no exception");
   exception
      when E : others => Put_Line ("T_target_c_dP: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_target_c_dP;
   procedure T_target_c_aG is
   begin
      Reset;
      G.T.Left.L.K := F_A;
      Put_Line ("T_target_c_aG: no exception");
   exception
      when E : others => Put_Line ("T_target_c_aG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_target_c_aG;
   procedure T_target_s_dG is
   begin
      Reset;
      G.R.Ov.S (1 .. 2) := Img2 (F_D);
      Put_Line ("T_target_s_dG: no exception");
   exception
      when E : others => Put_Line ("T_target_s_dG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_target_s_dG;
   procedure T_target_s_dP is
   begin
      Reset;
      GR.Ov.S (1 .. 2) := Img2 (F_P);
      Put_Line ("T_target_s_dP: no exception");
   exception
      when E : others => Put_Line ("T_target_s_dP: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_target_s_dP;
   procedure T_target_s_aG is
   begin
      Reset;
      G.T.Left.L.S (1 .. 2) := Img2 (F_A);
      Put_Line ("T_target_s_aG: no exception");
   exception
      when E : others => Put_Line ("T_target_s_aG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_target_s_aG;
   procedure T_cond_and_dG is
   begin
      Reset;
      if F_D = 1 and G.R.Ov.K = 5 then I := 1; end if;
      Put_Line ("T_cond_and_dG: no exception");
   exception
      when E : others => Put_Line ("T_cond_and_dG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_cond_and_dG;
   procedure T_cond_and_dP is
   begin
      Reset;
      if F_P = 1 and GR.Ov.K = 5 then I := 1; end if;
      Put_Line ("T_cond_and_dP: no exception");
   exception
      when E : others => Put_Line ("T_cond_and_dP: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_cond_and_dP;
   procedure T_cond_and_aG is
   begin
      Reset;
      if F_A = 1 and G.T.Left.L.K = 5 then I := 1; end if;
      Put_Line ("T_cond_and_aG: no exception");
   exception
      when E : others => Put_Line ("T_cond_and_aG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_cond_and_aG;
   procedure T_decl_dG is
   begin
      Reset;
      declare Y : Integer := F_D + G.R.Ov.K; begin I := Y; end;
      Put_Line ("T_decl_dG: no exception");
   exception
      when E : others => Put_Line ("T_decl_dG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_decl_dG;
   procedure T_decl_dP is
   begin
      Reset;
      declare Y : Integer := F_P + GR.Ov.K; begin I := Y; end;
      Put_Line ("T_decl_dP: no exception");
   exception
      when E : others => Put_Line ("T_decl_dP: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_decl_dP;
   procedure T_decl_aG is
   begin
      Reset;
      declare Y : Integer := F_A + G.T.Left.L.K; begin I := Y; end;
      Put_Line ("T_decl_aG: no exception");
   exception
      when E : others => Put_Line ("T_decl_aG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_decl_aG;
   procedure T_agg_delta_dG is
   begin
      Reset;
      LL := (Leaf'(G.R.Ov) with delta K => F_D);
      Put_Line ("T_agg_delta_dG: no exception");
   exception
      when E : others => Put_Line ("T_agg_delta_dG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_delta_dG;
   procedure T_agg_delta_dP is
   begin
      Reset;
      LL := (Leaf'(GR.Ov) with delta K => F_P);
      Put_Line ("T_agg_delta_dP: no exception");
   exception
      when E : others => Put_Line ("T_agg_delta_dP: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_delta_dP;
   procedure T_agg_delta_aG is
   begin
      Reset;
      LL := (Leaf'(G.T.Left.L) with delta K => F_A);
      Put_Line ("T_agg_delta_aG: no exception");
   exception
      when E : others => Put_Line ("T_agg_delta_aG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_delta_aG;
   procedure T_agg_delta2_dG is
   begin
      Reset;
      R2 := (R2 with delta K => F_D + G.R.Ov.K);
      Put_Line ("T_agg_delta2_dG: no exception");
   exception
      when E : others => Put_Line ("T_agg_delta2_dG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_delta2_dG;
   procedure T_agg_delta2_dP is
   begin
      Reset;
      R2 := (R2 with delta K => F_P + GR.Ov.K);
      Put_Line ("T_agg_delta2_dP: no exception");
   exception
      when E : others => Put_Line ("T_agg_delta2_dP: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_delta2_dP;
   procedure T_agg_delta2_aG is
   begin
      Reset;
      R2 := (R2 with delta K => F_A + G.T.Left.L.K);
      Put_Line ("T_agg_delta2_aG: no exception");
   exception
      when E : others => Put_Line ("T_agg_delta2_aG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_delta2_aG;
   procedure T_concat_dG is
   begin
      Reset;
      Str := G.R.Ov.S & Img2 (F_D);
      Put_Line ("T_concat_dG: no exception");
   exception
      when E : others => Put_Line ("T_concat_dG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_concat_dG;
   procedure T_concat_dP is
   begin
      Reset;
      Str := GR.Ov.S & Img2 (F_P);
      Put_Line ("T_concat_dP: no exception");
   exception
      when E : others => Put_Line ("T_concat_dP: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_concat_dP;
   procedure T_concat_aG is
   begin
      Reset;
      Str := G.T.Left.L.S & Img2 (F_A);
      Put_Line ("T_concat_aG: no exception");
   exception
      when E : others => Put_Line ("T_concat_aG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_concat_aG;
   procedure T_eq_dG is
   begin
      Reset;
      B := (Leaf'(K => F_D, S => "abcd") = Leaf'(G.R.Ov));
      Put_Line ("T_eq_dG: no exception");
   exception
      when E : others => Put_Line ("T_eq_dG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_eq_dG;
   procedure T_eq_dP is
   begin
      Reset;
      B := (Leaf'(K => F_P, S => "abcd") = Leaf'(GR.Ov));
      Put_Line ("T_eq_dP: no exception");
   exception
      when E : others => Put_Line ("T_eq_dP: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_eq_dP;
   procedure T_eq_aG is
   begin
      Reset;
      B := (Leaf'(K => F_A, S => "abcd") = Leaf'(G.T.Left.L));
      Put_Line ("T_eq_aG: no exception");
   exception
      when E : others => Put_Line ("T_eq_aG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_eq_aG;
   procedure T_membership_dG is
   begin
      Reset;
      B := F_D in 1 | G.R.Ov.K;
      Put_Line ("T_membership_dG: no exception");
   exception
      when E : others => Put_Line ("T_membership_dG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_membership_dG;
   procedure T_membership_dP is
   begin
      Reset;
      B := F_P in 1 | GR.Ov.K;
      Put_Line ("T_membership_dP: no exception");
   exception
      when E : others => Put_Line ("T_membership_dP: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_membership_dP;
   procedure T_membership_aG is
   begin
      Reset;
      B := F_A in 1 | G.T.Left.L.K;
      Put_Line ("T_membership_aG: no exception");
   exception
      when E : others => Put_Line ("T_membership_aG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_membership_aG;
   procedure T_agg_nested_dG is
   begin
      Reset;
      X := Node'(K => 1, L => G.R.Ov, Left => Node'(K => F_D, L => null, Left => null));
      Put_Line ("T_agg_nested_dG: no exception");
   exception
      when E : others => Put_Line ("T_agg_nested_dG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_nested_dG;
   procedure T_agg_nested_dP is
   begin
      Reset;
      X := Node'(K => 1, L => GR.Ov, Left => Node'(K => F_P, L => null, Left => null));
      Put_Line ("T_agg_nested_dP: no exception");
   exception
      when E : others => Put_Line ("T_agg_nested_dP: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_nested_dP;
   procedure T_agg_nested_aG is
   begin
      Reset;
      X := Node'(K => 1, L => G.T.Left.L, Left => Node'(K => F_A, L => null, Left => null));
      Put_Line ("T_agg_nested_aG: no exception");
   exception
      when E : others => Put_Line ("T_agg_nested_aG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_nested_aG;
   procedure T_agg_ext_dG is
   begin
      Reset;
      W := Wrap'(A => G.R.Ov.K, B => F_D, C => G.R.Ov);
      Put_Line ("T_agg_ext_dG: no exception");
   exception
      when E : others => Put_Line ("T_agg_ext_dG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_ext_dG;
   procedure T_agg_ext_dP is
   begin
      Reset;
      W := Wrap'(A => GR.Ov.K, B => F_P, C => GR.Ov);
      Put_Line ("T_agg_ext_dP: no exception");
   exception
      when E : others => Put_Line ("T_agg_ext_dP: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_ext_dP;
   procedure T_agg_ext_aG is
   begin
      Reset;
      W := Wrap'(A => G.T.Left.L.K, B => F_A, C => G.T.Left.L);
      Put_Line ("T_agg_ext_aG: no exception");
   exception
      when E : others => Put_Line ("T_agg_ext_aG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_agg_ext_aG;
   procedure T_ret_dG is
   begin
      Reset;
      I := Ret_dG;
      Put_Line ("T_ret_dG: no exception");
   exception
      when E : others => Put_Line ("T_ret_dG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_ret_dG;
   procedure T_ret_dP is
   begin
      Reset;
      I := Ret_dP;
      Put_Line ("T_ret_dP: no exception");
   exception
      when E : others => Put_Line ("T_ret_dP: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_ret_dP;
   procedure T_ret_aG is
   begin
      Reset;
      I := Ret_aG;
      Put_Line ("T_ret_aG: no exception");
   exception
      when E : others => Put_Line ("T_ret_aG: " & Ada.Exceptions.Exception_Name (E) & " " & Ada.Exceptions.Exception_Message (E));
   end T_ret_aG;
begin
   if Ada.Command_Line.Argument_Count = 0 then
      T_agg_rec_dG;
      T_agg_rec_dP;
      T_agg_rec_aG;
      T_agg_alloc_dG;
      T_agg_alloc_dP;
      T_agg_alloc_aG;
      T_agg_arr_dG;
      T_agg_arr_dP;
      T_agg_arr_aG;
      T_bin_deref_dG;
      T_bin_deref_dP;
      T_bin_deref_aG;
      T_target_dG;
      T_target_dP;
      T_target_aG;
      T_target_c_dG;
      T_target_c_dP;
      T_target_c_aG;
      T_target_s_dG;
      T_target_s_dP;
      T_target_s_aG;
      T_cond_and_dG;
      T_cond_and_dP;
      T_cond_and_aG;
      T_decl_dG;
      T_decl_dP;
      T_decl_aG;
      T_agg_delta_dG;
      T_agg_delta_dP;
      T_agg_delta_aG;
      T_agg_delta2_dG;
      T_agg_delta2_dP;
      T_agg_delta2_aG;
      T_concat_dG;
      T_concat_dP;
      T_concat_aG;
      T_eq_dG;
      T_eq_dP;
      T_eq_aG;
      T_membership_dG;
      T_membership_dP;
      T_membership_aG;
      T_agg_nested_dG;
      T_agg_nested_dP;
      T_agg_nested_aG;
      T_agg_ext_dG;
      T_agg_ext_dP;
      T_agg_ext_aG;
      T_ret_dG;
      T_ret_dP;
      T_ret_aG;
   else
      if Ada.Command_Line.Argument (1) = "T_agg_rec_dG" then T_agg_rec_dG; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_rec_dP" then T_agg_rec_dP; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_rec_aG" then T_agg_rec_aG; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_alloc_dG" then T_agg_alloc_dG; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_alloc_dP" then T_agg_alloc_dP; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_alloc_aG" then T_agg_alloc_aG; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_arr_dG" then T_agg_arr_dG; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_arr_dP" then T_agg_arr_dP; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_arr_aG" then T_agg_arr_aG; end if;
      if Ada.Command_Line.Argument (1) = "T_bin_deref_dG" then T_bin_deref_dG; end if;
      if Ada.Command_Line.Argument (1) = "T_bin_deref_dP" then T_bin_deref_dP; end if;
      if Ada.Command_Line.Argument (1) = "T_bin_deref_aG" then T_bin_deref_aG; end if;
      if Ada.Command_Line.Argument (1) = "T_target_dG" then T_target_dG; end if;
      if Ada.Command_Line.Argument (1) = "T_target_dP" then T_target_dP; end if;
      if Ada.Command_Line.Argument (1) = "T_target_aG" then T_target_aG; end if;
      if Ada.Command_Line.Argument (1) = "T_target_c_dG" then T_target_c_dG; end if;
      if Ada.Command_Line.Argument (1) = "T_target_c_dP" then T_target_c_dP; end if;
      if Ada.Command_Line.Argument (1) = "T_target_c_aG" then T_target_c_aG; end if;
      if Ada.Command_Line.Argument (1) = "T_target_s_dG" then T_target_s_dG; end if;
      if Ada.Command_Line.Argument (1) = "T_target_s_dP" then T_target_s_dP; end if;
      if Ada.Command_Line.Argument (1) = "T_target_s_aG" then T_target_s_aG; end if;
      if Ada.Command_Line.Argument (1) = "T_cond_and_dG" then T_cond_and_dG; end if;
      if Ada.Command_Line.Argument (1) = "T_cond_and_dP" then T_cond_and_dP; end if;
      if Ada.Command_Line.Argument (1) = "T_cond_and_aG" then T_cond_and_aG; end if;
      if Ada.Command_Line.Argument (1) = "T_decl_dG" then T_decl_dG; end if;
      if Ada.Command_Line.Argument (1) = "T_decl_dP" then T_decl_dP; end if;
      if Ada.Command_Line.Argument (1) = "T_decl_aG" then T_decl_aG; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_delta_dG" then T_agg_delta_dG; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_delta_dP" then T_agg_delta_dP; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_delta_aG" then T_agg_delta_aG; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_delta2_dG" then T_agg_delta2_dG; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_delta2_dP" then T_agg_delta2_dP; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_delta2_aG" then T_agg_delta2_aG; end if;
      if Ada.Command_Line.Argument (1) = "T_concat_dG" then T_concat_dG; end if;
      if Ada.Command_Line.Argument (1) = "T_concat_dP" then T_concat_dP; end if;
      if Ada.Command_Line.Argument (1) = "T_concat_aG" then T_concat_aG; end if;
      if Ada.Command_Line.Argument (1) = "T_eq_dG" then T_eq_dG; end if;
      if Ada.Command_Line.Argument (1) = "T_eq_dP" then T_eq_dP; end if;
      if Ada.Command_Line.Argument (1) = "T_eq_aG" then T_eq_aG; end if;
      if Ada.Command_Line.Argument (1) = "T_membership_dG" then T_membership_dG; end if;
      if Ada.Command_Line.Argument (1) = "T_membership_dP" then T_membership_dP; end if;
      if Ada.Command_Line.Argument (1) = "T_membership_aG" then T_membership_aG; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_nested_dG" then T_agg_nested_dG; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_nested_dP" then T_agg_nested_dP; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_nested_aG" then T_agg_nested_aG; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_ext_dG" then T_agg_ext_dG; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_ext_dP" then T_agg_ext_dP; end if;
      if Ada.Command_Line.Argument (1) = "T_agg_ext_aG" then T_agg_ext_aG; end if;
      if Ada.Command_Line.Argument (1) = "T_ret_dG" then T_ret_dG; end if;
      if Ada.Command_Line.Argument (1) = "T_ret_dP" then T_ret_dP; end if;
      if Ada.Command_Line.Argument (1) = "T_ret_aG" then T_ret_aG; end if;
   end if;
end Opt_Variant_Recheck;

--  TEST: run -gnatX0
--  VALGRIND-ACCESS
--  MEMCHECK: both the invalid reads matter; leaks are not checked: a
--  component of an aggregate already allocated when another raises is lost
--  OUTPUT: T_agg_rec_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:97 discriminant check failed
--  OUTPUT: T_agg_rec_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:105 discriminant check failed
--  OUTPUT: T_agg_rec_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:113 access check failed
--  OUTPUT: T_agg_alloc_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:121 discriminant check failed
--  OUTPUT: T_agg_alloc_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:129 discriminant check failed
--  OUTPUT: T_agg_alloc_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:137 access check failed
--  OUTPUT: T_agg_arr_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:145 discriminant check failed
--  OUTPUT: T_agg_arr_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:153 discriminant check failed
--  OUTPUT: T_agg_arr_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:161 access check failed
--  OUTPUT: T_bin_deref_dG: no exception
--  OUTPUT: T_bin_deref_dP: no exception
--  OUTPUT: T_bin_deref_aG: no exception
--  OUTPUT: T_target_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:193 discriminant check failed
--  OUTPUT: T_target_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:201 discriminant check failed
--  OUTPUT: T_target_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:209 access check failed
--  OUTPUT: T_target_c_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:217 discriminant check failed
--  OUTPUT: T_target_c_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:225 discriminant check failed
--  OUTPUT: T_target_c_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:233 access check failed
--  OUTPUT: T_target_s_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:241 discriminant check failed
--  OUTPUT: T_target_s_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:249 discriminant check failed
--  OUTPUT: T_target_s_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:257 access check failed
--  OUTPUT: T_cond_and_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:265 discriminant check failed
--  OUTPUT: T_cond_and_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:273 discriminant check failed
--  OUTPUT: T_cond_and_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:281 access check failed
--  OUTPUT: T_decl_dG: no exception
--  OUTPUT: T_decl_dP: no exception
--  OUTPUT: T_decl_aG: no exception
--  OUTPUT: T_agg_delta_dG: PROGRAM_ERROR System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: T_agg_delta_dP: PROGRAM_ERROR System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: T_agg_delta_aG: PROGRAM_ERROR System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: T_agg_delta2_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:337 discriminant check failed
--  OUTPUT: T_agg_delta2_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:345 discriminant check failed
--  OUTPUT: T_agg_delta2_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:353 access check failed
--  OUTPUT: T_concat_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:361 discriminant check failed
--  OUTPUT: T_concat_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:369 discriminant check failed
--  OUTPUT: T_concat_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:377 access check failed
--  OUTPUT: T_eq_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:385 discriminant check failed
--  OUTPUT: T_eq_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:393 discriminant check failed
--  OUTPUT: T_eq_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:401 access check failed
--  OUTPUT: T_membership_dG: no exception
--  OUTPUT: T_membership_dP: no exception
--  OUTPUT: T_membership_aG: no exception
--  OUTPUT: T_agg_nested_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:433 discriminant check failed
--  OUTPUT: T_agg_nested_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:441 discriminant check failed
--  OUTPUT: T_agg_nested_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:449 access check failed
--  OUTPUT: T_agg_ext_dG: PROGRAM_ERROR System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: T_agg_ext_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:465 discriminant check failed
--  OUTPUT: T_agg_ext_aG: PROGRAM_ERROR System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: T_ret_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:84 discriminant check failed
--  OUTPUT: T_ret_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:88 discriminant check failed
--  OUTPUT: T_ret_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:92 access check failed
--  TEST: run -gnatX0 -O2
--  OUTPUT: T_agg_rec_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:97 discriminant check failed
--  OUTPUT: T_agg_rec_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:105 discriminant check failed
--  OUTPUT: T_agg_rec_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:113 access check failed
--  OUTPUT: T_agg_alloc_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:121 discriminant check failed
--  OUTPUT: T_agg_alloc_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:129 discriminant check failed
--  OUTPUT: T_agg_alloc_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:137 access check failed
--  OUTPUT: T_agg_arr_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:145 discriminant check failed
--  OUTPUT: T_agg_arr_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:153 discriminant check failed
--  OUTPUT: T_agg_arr_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:161 access check failed
--  OUTPUT: T_bin_deref_dG: no exception
--  OUTPUT: T_bin_deref_dP: no exception
--  OUTPUT: T_bin_deref_aG: no exception
--  OUTPUT: T_target_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:193 discriminant check failed
--  OUTPUT: T_target_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:201 discriminant check failed
--  OUTPUT: T_target_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:209 access check failed
--  OUTPUT: T_target_c_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:217 discriminant check failed
--  OUTPUT: T_target_c_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:225 discriminant check failed
--  OUTPUT: T_target_c_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:233 access check failed
--  OUTPUT: T_target_s_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:241 discriminant check failed
--  OUTPUT: T_target_s_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:249 discriminant check failed
--  OUTPUT: T_target_s_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:257 access check failed
--  OUTPUT: T_cond_and_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:265 discriminant check failed
--  OUTPUT: T_cond_and_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:273 discriminant check failed
--  OUTPUT: T_cond_and_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:281 access check failed
--  OUTPUT: T_decl_dG: no exception
--  OUTPUT: T_decl_dP: no exception
--  OUTPUT: T_decl_aG: no exception
--  OUTPUT: T_agg_delta_dG: PROGRAM_ERROR System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: T_agg_delta_dP: PROGRAM_ERROR System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: T_agg_delta_aG: PROGRAM_ERROR System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: T_agg_delta2_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:337 discriminant check failed
--  OUTPUT: T_agg_delta2_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:345 discriminant check failed
--  OUTPUT: T_agg_delta2_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:353 access check failed
--  OUTPUT: T_concat_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:361 discriminant check failed
--  OUTPUT: T_concat_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:369 discriminant check failed
--  OUTPUT: T_concat_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:377 access check failed
--  OUTPUT: T_eq_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:385 discriminant check failed
--  OUTPUT: T_eq_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:393 discriminant check failed
--  OUTPUT: T_eq_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:401 access check failed
--  OUTPUT: T_membership_dG: no exception
--  OUTPUT: T_membership_dP: no exception
--  OUTPUT: T_membership_aG: no exception
--  OUTPUT: T_agg_nested_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:433 discriminant check failed
--  OUTPUT: T_agg_nested_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:441 discriminant check failed
--  OUTPUT: T_agg_nested_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:449 access check failed
--  OUTPUT: T_agg_ext_dG: PROGRAM_ERROR System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: T_agg_ext_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:465 discriminant check failed
--  OUTPUT: T_agg_ext_aG: PROGRAM_ERROR System.Optional_Pins.Raise_In_Use: optional object is in use
--  OUTPUT: T_ret_dG: CONSTRAINT_ERROR opt_variant_recheck.adb:84 discriminant check failed
--  OUTPUT: T_ret_dP: CONSTRAINT_ERROR opt_variant_recheck.adb:88 discriminant check failed
--  OUTPUT: T_ret_aG: CONSTRAINT_ERROR opt_variant_recheck.adb:92 access check failed
