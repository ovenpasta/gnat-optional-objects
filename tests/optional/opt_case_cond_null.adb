--  A null condition, operand of a short circuit or selector of a case raises
--  Constraint_Error (T checks the values, Raised the exceptions, both with the
--  number of the function calls); "others" does not cover null

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Case_Cond_Null is
   subtype OI is null or Integer;
   Calls, Cnt, Bad, Tot : Natural := 0;
   function Pr (X : Integer) return Boolean is begin Calls := Calls + 1; return X mod 2 = 0; end Pr;
   subtype S is Integer range 1 .. 10;
   subtype OS is null or S;
   subtype E is Integer with Dynamic_Predicate => Pr (E);
   subtype OE is null or E;
   subtype Big is OI with Dynamic_Predicate => Big = null or else Big > 5;
   type D is null or range 1 .. 10;
   subtype DV is not null D;
   type En is (Red, Green, Blue);
   subtype Oen is null or En;
   N : OI; V : OI := 4; Nd : D; Ne : Oen; Nl : null or Long_Float; Ns : OS; Nb : null or Boolean; Vb : null or Boolean := True;
   Vn : OI with Volatile; K : Integer := 4; Kb : Boolean := True; Kd : DV := 3;
   Vv : OI := 4 with Volatile;
   function F (X : OI) return OI is begin Cnt := Cnt + 1; return X; end F;
   function G (X : Integer) return Integer is begin Cnt := Cnt + 1; return X; end G;
   function B (X : null or Boolean) return null or Boolean is begin Cnt := Cnt + 1; return X; end B;
   procedure T (L : Integer; R, X : Boolean; C : Natural := 0) is
   begin
      Tot := Tot + 1;
      if R /= X or Cnt /= C or Calls /= 0 then Bad := Bad + 1; Put_Line ("BAD" & L'Image & R'Image & Cnt'Image & Calls'Image); end if;
      Cnt := 0; Calls := 0;
   end T;
   procedure Raised (L : Integer; C : Natural) is
   begin Tot := Tot + 1; if Cnt /= C then Bad := Bad + 1; Put_Line ("BADR" & L'Image & Cnt'Image); end if; Cnt := 0; end Raised;
   procedure No (L : Integer) is begin Tot := Tot + 1; Bad := Bad + 1; Cnt := 0; Put_Line ("NOT RAISED" & L'Image); end No;
   procedure P0 is
   begin
      begin Vb := True; if Nb and then Kb then K := 4; end if; No (1); exception when Constraint_Error => Raised (1, 0); end;
      begin Vb := True; while Nb and then Kb loop K := 4; exit; end loop; No (2); exception when Constraint_Error => Raised (2, 0); end;
      begin Vb := True; loop exit when Nb and then Kb; exit; end loop; No (3); exception when Constraint_Error => Raised (3, 0); end;
      begin Vb := True; K := (if Nb and then Kb then 4 else 4); No (4); exception when Constraint_Error => Raised (4, 0); end;
      begin Vb := True; Kb := Nb and then Kb;  No (5); exception when Constraint_Error => Raised (5, 0); end;
      begin Vb := True; Vb := Nb and then Kb; Vb := True; No (6); exception when Constraint_Error => Raised (6, 0); end;
      begin Vb := True; if Kb and then (Nb and then Kb) then null; end if; No (7); exception when Constraint_Error => Raised (7, 0); end;
      begin Vb := True; Kb := (for all I in 1 .. 1 => Nb and then Kb); No (8); exception when Constraint_Error => Raised (8, 0); end;
      begin Vb := True; if False then null; elsif Nb and then Kb then null; end if; No (9); exception when Constraint_Error => Raised (9, 0); end;
      begin Vb := True; pragma Assert (Nb and then Kb); No (10); exception when Constraint_Error => Raised (10, 0); end;
      begin Vb := True; case Boolean'(Nb and then Kb) is when True => null; when False => null; end case; No (11); exception when Constraint_Error => Raised (11, 0); end;
      begin Vb := True; if Nb or else Kb then K := 4; end if; No (12); exception when Constraint_Error => Raised (12, 0); end;
      begin Vb := True; while Nb or else Kb loop K := 4; exit; end loop; No (13); exception when Constraint_Error => Raised (13, 0); end;
      begin Vb := True; loop exit when Nb or else Kb; exit; end loop; No (14); exception when Constraint_Error => Raised (14, 0); end;
      begin Vb := True; K := (if Nb or else Kb then 4 else 4); No (15); exception when Constraint_Error => Raised (15, 0); end;
      begin Vb := True; Kb := Nb or else Kb;  No (16); exception when Constraint_Error => Raised (16, 0); end;
      begin Vb := True; Vb := Nb or else Kb; Vb := True; No (17); exception when Constraint_Error => Raised (17, 0); end;
      begin Vb := True; if Kb and then (Nb or else Kb) then null; end if; No (18); exception when Constraint_Error => Raised (18, 0); end;
      begin Vb := True; Kb := (for all I in 1 .. 1 => Nb or else Kb); No (19); exception when Constraint_Error => Raised (19, 0); end;
      begin Vb := True; if False then null; elsif Nb or else Kb then null; end if; No (20); exception when Constraint_Error => Raised (20, 0); end;
      begin Vb := True; pragma Assert (Nb or else Kb); No (21); exception when Constraint_Error => Raised (21, 0); end;
      begin Vb := True; case Boolean'(Nb or else Kb) is when True => null; when False => null; end case; No (22); exception when Constraint_Error => Raised (22, 0); end;
      begin Vb := True; if Kb and then Nb then K := 4; end if; No (23); exception when Constraint_Error => Raised (23, 0); end;
      begin Vb := True; while Kb and then Nb loop K := 4; exit; end loop; No (24); exception when Constraint_Error => Raised (24, 0); end;
      begin Vb := True; loop exit when Kb and then Nb; exit; end loop; No (25); exception when Constraint_Error => Raised (25, 0); end;
      begin Vb := True; K := (if Kb and then Nb then 4 else 4); No (26); exception when Constraint_Error => Raised (26, 0); end;
      begin Vb := True; Kb := Kb and then Nb;  No (27); exception when Constraint_Error => Raised (27, 0); end;
      begin Vb := True; Vb := Kb and then Nb; Vb := True; No (28); exception when Constraint_Error => Raised (28, 0); end;
      begin Vb := True; if Kb and then (Kb and then Nb) then null; end if; No (29); exception when Constraint_Error => Raised (29, 0); end;
      begin Vb := True; if False then null; elsif Kb and then Nb then null; end if; No (30); exception when Constraint_Error => Raised (30, 0); end;
      begin Vb := True; pragma Assert (Kb and then Nb); No (31); exception when Constraint_Error => Raised (31, 0); end;
      begin Vb := True; case Boolean'(Kb and then Nb) is when True => null; when False => null; end case; No (32); exception when Constraint_Error => Raised (32, 0); end;
      begin Vb := True; if Kb and then B (Nb) then K := 4; end if; No (33); exception when Constraint_Error => Raised (33, 1); end;
      begin Vb := True; while Kb and then B (Nb) loop K := 4; exit; end loop; No (34); exception when Constraint_Error => Raised (34, 1); end;
      begin Vb := True; loop exit when Kb and then B (Nb); exit; end loop; No (35); exception when Constraint_Error => Raised (35, 1); end;
      begin Vb := True; K := (if Kb and then B (Nb) then 4 else 4); No (36); exception when Constraint_Error => Raised (36, 1); end;
      begin Vb := True; Kb := Kb and then B (Nb);  No (37); exception when Constraint_Error => Raised (37, 1); end;
      begin Vb := True; Vb := Kb and then B (Nb); Vb := True; No (38); exception when Constraint_Error => Raised (38, 1); end;
      begin Vb := True; if Kb and then (Kb and then B (Nb)) then null; end if; No (39); exception when Constraint_Error => Raised (39, 1); end;
      begin Vb := True; if False then null; elsif Kb and then B (Nb) then null; end if; No (40); exception when Constraint_Error => Raised (40, 1); end;
      begin Vb := True; pragma Assert (Kb and then B (Nb)); No (41); exception when Constraint_Error => Raised (41, 1); end;
      begin Vb := True; case Boolean'(Kb and then B (Nb)) is when True => null; when False => null; end case; No (42); exception when Constraint_Error => Raised (42, 1); end;
      begin Vb := True; if B (Nb) and then B (Kb) then K := 4; end if; No (43); exception when Constraint_Error => Raised (43, 1); end;
      begin Vb := True; while B (Nb) and then B (Kb) loop K := 4; exit; end loop; No (44); exception when Constraint_Error => Raised (44, 1); end;
      begin Vb := True; loop exit when B (Nb) and then B (Kb); exit; end loop; No (45); exception when Constraint_Error => Raised (45, 1); end;
      begin Vb := True; K := (if B (Nb) and then B (Kb) then 4 else 4); No (46); exception when Constraint_Error => Raised (46, 1); end;
      begin Vb := True; Kb := B (Nb) and then B (Kb);  No (47); exception when Constraint_Error => Raised (47, 1); end;
      begin Vb := True; Vb := B (Nb) and then B (Kb); Vb := True; No (48); exception when Constraint_Error => Raised (48, 1); end;
      begin Vb := True; if Kb and then (B (Nb) and then B (Kb)) then null; end if; No (49); exception when Constraint_Error => Raised (49, 1); end;
      begin Vb := True; if False then null; elsif B (Nb) and then B (Kb) then null; end if; No (50); exception when Constraint_Error => Raised (50, 1); end;
      begin Vb := True; pragma Assert (B (Nb) and then B (Kb)); No (51); exception when Constraint_Error => Raised (51, 1); end;
      begin Vb := True; case Boolean'(B (Nb) and then B (Kb)) is when True => null; when False => null; end case; No (52); exception when Constraint_Error => Raised (52, 1); end;
      begin Vb := True; if B (Nb) or else B (Kb) then K := 4; end if; No (53); exception when Constraint_Error => Raised (53, 1); end;
      begin Vb := True; while B (Nb) or else B (Kb) loop K := 4; exit; end loop; No (54); exception when Constraint_Error => Raised (54, 1); end;
      begin Vb := True; loop exit when B (Nb) or else B (Kb); exit; end loop; No (55); exception when Constraint_Error => Raised (55, 1); end;
      begin Vb := True; K := (if B (Nb) or else B (Kb) then 4 else 4); No (56); exception when Constraint_Error => Raised (56, 1); end;
      begin Vb := True; Kb := B (Nb) or else B (Kb);  No (57); exception when Constraint_Error => Raised (57, 1); end;
      begin Vb := True; Vb := B (Nb) or else B (Kb); Vb := True; No (58); exception when Constraint_Error => Raised (58, 1); end;
      begin Vb := True; if Kb and then (B (Nb) or else B (Kb)) then null; end if; No (59); exception when Constraint_Error => Raised (59, 1); end;
      begin Vb := True; if False then null; elsif B (Nb) or else B (Kb) then null; end if; No (60); exception when Constraint_Error => Raised (60, 1); end;
   end P0;

   procedure P1 is
   begin
      begin Vb := True; pragma Assert (B (Nb) or else B (Kb)); No (61); exception when Constraint_Error => Raised (61, 1); end;
      begin Vb := True; case Boolean'(B (Nb) or else B (Kb)) is when True => null; when False => null; end case; No (62); exception when Constraint_Error => Raised (62, 1); end;
      begin Vb := True; if B (True) and then B (Nb) then K := 4; end if; No (63); exception when Constraint_Error => Raised (63, 2); end;
      begin Vb := True; while B (True) and then B (Nb) loop K := 4; exit; end loop; No (64); exception when Constraint_Error => Raised (64, 2); end;
      begin Vb := True; loop exit when B (True) and then B (Nb); exit; end loop; No (65); exception when Constraint_Error => Raised (65, 2); end;
      begin Vb := True; K := (if B (True) and then B (Nb) then 4 else 4); No (66); exception when Constraint_Error => Raised (66, 2); end;
      begin Vb := True; Kb := B (True) and then B (Nb);  No (67); exception when Constraint_Error => Raised (67, 2); end;
      begin Vb := True; Vb := B (True) and then B (Nb); Vb := True; No (68); exception when Constraint_Error => Raised (68, 2); end;
      begin Vb := True; if Kb and then (B (True) and then B (Nb)) then null; end if; No (69); exception when Constraint_Error => Raised (69, 2); end;
      begin Vb := True; if False then null; elsif B (True) and then B (Nb) then null; end if; No (70); exception when Constraint_Error => Raised (70, 2); end;
      begin Vb := True; pragma Assert (B (True) and then B (Nb)); No (71); exception when Constraint_Error => Raised (71, 2); end;
      begin Vb := True; case Boolean'(B (True) and then B (Nb)) is when True => null; when False => null; end case; No (72); exception when Constraint_Error => Raised (72, 2); end;
      begin Vb := True; if B (False) or else B (Nb) then K := 4; end if; No (73); exception when Constraint_Error => Raised (73, 2); end;
      begin Vb := True; while B (False) or else B (Nb) loop K := 4; exit; end loop; No (74); exception when Constraint_Error => Raised (74, 2); end;
      begin Vb := True; loop exit when B (False) or else B (Nb); exit; end loop; No (75); exception when Constraint_Error => Raised (75, 2); end;
      begin Vb := True; K := (if B (False) or else B (Nb) then 4 else 4); No (76); exception when Constraint_Error => Raised (76, 2); end;
      begin Vb := True; Kb := B (False) or else B (Nb);  No (77); exception when Constraint_Error => Raised (77, 2); end;
      begin Vb := True; Vb := B (False) or else B (Nb); Vb := True; No (78); exception when Constraint_Error => Raised (78, 2); end;
      begin Vb := True; if Kb and then (B (False) or else B (Nb)) then null; end if; No (79); exception when Constraint_Error => Raised (79, 2); end;
      begin Vb := True; if False then null; elsif B (False) or else B (Nb) then null; end if; No (80); exception when Constraint_Error => Raised (80, 2); end;
      begin Vb := True; pragma Assert (B (False) or else B (Nb)); No (81); exception when Constraint_Error => Raised (81, 2); end;
      begin Vb := True; case Boolean'(B (False) or else B (Nb)) is when True => null; when False => null; end case; No (82); exception when Constraint_Error => Raised (82, 2); end;
      begin Vb := True; if Nb and then False then K := 4; end if; No (83); exception when Constraint_Error => Raised (83, 0); end;
      begin Vb := True; while Nb and then False loop K := 4; exit; end loop; No (84); exception when Constraint_Error => Raised (84, 0); end;
      begin Vb := True; loop exit when Nb and then False; exit; end loop; No (85); exception when Constraint_Error => Raised (85, 0); end;
      begin Vb := True; K := (if Nb and then False then 4 else 4); No (86); exception when Constraint_Error => Raised (86, 0); end;
      begin Vb := True; Kb := Nb and then False;  No (87); exception when Constraint_Error => Raised (87, 0); end;
      begin Vb := True; Vb := Nb and then False; Vb := True; No (88); exception when Constraint_Error => Raised (88, 0); end;
      begin Vb := True; if Kb and then (Nb and then False) then null; end if; No (89); exception when Constraint_Error => Raised (89, 0); end;
      begin Vb := True; Kb := (for all I in 1 .. 1 => Nb and then False); No (90); exception when Constraint_Error => Raised (90, 0); end;
      begin Vb := True; if False then null; elsif Nb and then False then null; end if; No (91); exception when Constraint_Error => Raised (91, 0); end;
      begin Vb := True; pragma Assert (Nb and then False); No (92); exception when Constraint_Error => Raised (92, 0); end;
      begin Vb := True; case Boolean'(Nb and then False) is when True => null; when False => null; end case; No (93); exception when Constraint_Error => Raised (93, 0); end;
      begin Vb := True; if Nb or else True then K := 4; end if; No (94); exception when Constraint_Error => Raised (94, 0); end;
      begin Vb := True; while Nb or else True loop K := 4; exit; end loop; No (95); exception when Constraint_Error => Raised (95, 0); end;
      begin Vb := True; loop exit when Nb or else True; exit; end loop; No (96); exception when Constraint_Error => Raised (96, 0); end;
      begin Vb := True; K := (if Nb or else True then 4 else 4); No (97); exception when Constraint_Error => Raised (97, 0); end;
      begin Vb := True; Kb := Nb or else True;  No (98); exception when Constraint_Error => Raised (98, 0); end;
      begin Vb := True; Vb := Nb or else True; Vb := True; No (99); exception when Constraint_Error => Raised (99, 0); end;
      begin Vb := True; if Kb and then (Nb or else True) then null; end if; No (100); exception when Constraint_Error => Raised (100, 0); end;
      begin Vb := True; Kb := (for all I in 1 .. 1 => Nb or else True); No (101); exception when Constraint_Error => Raised (101, 0); end;
      begin Vb := True; if False then null; elsif Nb or else True then null; end if; No (102); exception when Constraint_Error => Raised (102, 0); end;
      begin Vb := True; pragma Assert (Nb or else True); No (103); exception when Constraint_Error => Raised (103, 0); end;
      begin Vb := True; case Boolean'(Nb or else True) is when True => null; when False => null; end case; No (104); exception when Constraint_Error => Raised (104, 0); end;
      begin Vb := True; if (Kb and then Nb) or else Kb then K := 4; end if; No (105); exception when Constraint_Error => Raised (105, 0); end;
      begin Vb := True; while (Kb and then Nb) or else Kb loop K := 4; exit; end loop; No (106); exception when Constraint_Error => Raised (106, 0); end;
      begin Vb := True; loop exit when (Kb and then Nb) or else Kb; exit; end loop; No (107); exception when Constraint_Error => Raised (107, 0); end;
      begin Vb := True; K := (if (Kb and then Nb) or else Kb then 4 else 4); No (108); exception when Constraint_Error => Raised (108, 0); end;
      begin Vb := True; Kb := (Kb and then Nb) or else Kb;  No (109); exception when Constraint_Error => Raised (109, 0); end;
      begin Vb := True; Vb := (Kb and then Nb) or else Kb; Vb := True; No (110); exception when Constraint_Error => Raised (110, 0); end;
      begin Vb := True; if Kb and then ((Kb and then Nb) or else Kb) then null; end if; No (111); exception when Constraint_Error => Raised (111, 0); end;
      begin Vb := True; if False then null; elsif (Kb and then Nb) or else Kb then null; end if; No (112); exception when Constraint_Error => Raised (112, 0); end;
      begin Vb := True; pragma Assert ((Kb and then Nb) or else Kb); No (113); exception when Constraint_Error => Raised (113, 0); end;
      begin Vb := True; case Boolean'((Kb and then Nb) or else Kb) is when True => null; when False => null; end case; No (114); exception when Constraint_Error => Raised (114, 0); end;
      begin Vb := True; if not Nb or else Kb then K := 4; end if; No (115); exception when Constraint_Error => Raised (115, 0); end;
      begin Vb := True; while not Nb or else Kb loop K := 4; exit; end loop; No (116); exception when Constraint_Error => Raised (116, 0); end;
      begin Vb := True; loop exit when not Nb or else Kb; exit; end loop; No (117); exception when Constraint_Error => Raised (117, 0); end;
      begin Vb := True; K := (if not Nb or else Kb then 4 else 4); No (118); exception when Constraint_Error => Raised (118, 0); end;
      begin Vb := True; Kb := not Nb or else Kb;  No (119); exception when Constraint_Error => Raised (119, 0); end;
      begin Vb := True; Vb := not Nb or else Kb; Vb := True; No (120); exception when Constraint_Error => Raised (120, 0); end;
   end P1;

   procedure P2 is
   begin
      begin Vb := True; if Kb and then (not Nb or else Kb) then null; end if; No (121); exception when Constraint_Error => Raised (121, 0); end;
      begin Vb := True; Kb := (for all I in 1 .. 1 => not Nb or else Kb); No (122); exception when Constraint_Error => Raised (122, 0); end;
      begin Vb := True; if False then null; elsif not Nb or else Kb then null; end if; No (123); exception when Constraint_Error => Raised (123, 0); end;
      begin Vb := True; pragma Assert (not Nb or else Kb); No (124); exception when Constraint_Error => Raised (124, 0); end;
      begin Vb := True; case Boolean'(not Nb or else Kb) is when True => null; when False => null; end case; No (125); exception when Constraint_Error => Raised (125, 0); end;
      begin Vb := True; if B (Nb) and then False then K := 4; end if; No (126); exception when Constraint_Error => Raised (126, 1); end;
      begin Vb := True; while B (Nb) and then False loop K := 4; exit; end loop; No (127); exception when Constraint_Error => Raised (127, 1); end;
      begin Vb := True; loop exit when B (Nb) and then False; exit; end loop; No (128); exception when Constraint_Error => Raised (128, 1); end;
      begin Vb := True; K := (if B (Nb) and then False then 4 else 4); No (129); exception when Constraint_Error => Raised (129, 1); end;
      begin Vb := True; Kb := B (Nb) and then False;  No (130); exception when Constraint_Error => Raised (130, 1); end;
      begin Vb := True; Vb := B (Nb) and then False; Vb := True; No (131); exception when Constraint_Error => Raised (131, 1); end;
      begin Vb := True; if Kb and then (B (Nb) and then False) then null; end if; No (132); exception when Constraint_Error => Raised (132, 1); end;
      begin Vb := True; if False then null; elsif B (Nb) and then False then null; end if; No (133); exception when Constraint_Error => Raised (133, 1); end;
      begin Vb := True; pragma Assert (B (Nb) and then False); No (134); exception when Constraint_Error => Raised (134, 1); end;
      begin Vb := True; case Boolean'(B (Nb) and then False) is when True => null; when False => null; end case; No (135); exception when Constraint_Error => Raised (135, 1); end;
      begin Vb := True; if B (Nb) then K := 4; end if; No (136); exception when Constraint_Error => Raised (136, 1); end;
      begin Vb := True; while B (Nb) loop K := 4; exit; end loop; No (137); exception when Constraint_Error => Raised (137, 1); end;
      begin Vb := True; loop exit when B (Nb); exit; end loop; No (138); exception when Constraint_Error => Raised (138, 1); end;
      begin Vb := True; K := (if B (Nb) then 4 else 4); No (139); exception when Constraint_Error => Raised (139, 1); end;
      begin Vb := True; Kb := B (Nb);  No (140); exception when Constraint_Error => Raised (140, 1); end;
      begin Vb := True; if Kb and then (B (Nb)) then null; end if; No (141); exception when Constraint_Error => Raised (141, 1); end;
      begin Vb := True; if False then null; elsif B (Nb) then null; end if; No (142); exception when Constraint_Error => Raised (142, 1); end;
      begin Vb := True; pragma Assert (B (Nb)); No (143); exception when Constraint_Error => Raised (143, 1); end;
      begin Vb := True; case Boolean'(B (Nb)) is when True => null; when False => null; end case; No (144); exception when Constraint_Error => Raised (144, 1); end;
      begin Vb := True; if Vb and then (Vb and then B (Nb)) then K := 4; end if; No (145); exception when Constraint_Error => Raised (145, 1); end;
      begin Vb := True; while Vb and then (Vb and then B (Nb)) loop K := 4; exit; end loop; No (146); exception when Constraint_Error => Raised (146, 1); end;
      begin Vb := True; loop exit when Vb and then (Vb and then B (Nb)); exit; end loop; No (147); exception when Constraint_Error => Raised (147, 1); end;
      begin Vb := True; K := (if Vb and then (Vb and then B (Nb)) then 4 else 4); No (148); exception when Constraint_Error => Raised (148, 1); end;
      begin Vb := True; Kb := Vb and then (Vb and then B (Nb));  No (149); exception when Constraint_Error => Raised (149, 1); end;
      begin Vb := True; Vb := Vb and then (Vb and then B (Nb)); Vb := True; No (150); exception when Constraint_Error => Raised (150, 1); end;
      begin Vb := True; if Kb and then (Vb and then (Vb and then B (Nb))) then null; end if; No (151); exception when Constraint_Error => Raised (151, 1); end;
      begin Vb := True; if False then null; elsif Vb and then (Vb and then B (Nb)) then null; end if; No (152); exception when Constraint_Error => Raised (152, 1); end;
      begin Vb := True; pragma Assert (Vb and then (Vb and then B (Nb))); No (153); exception when Constraint_Error => Raised (153, 1); end;
      begin Vb := True; case Boolean'(Vb and then (Vb and then B (Nb))) is when True => null; when False => null; end case; No (154); exception when Constraint_Error => Raised (154, 1); end;
      begin Vb := True; if Nb and then Nb then K := 4; end if; No (155); exception when Constraint_Error => Raised (155, 0); end;
      begin Vb := True; while Nb and then Nb loop K := 4; exit; end loop; No (156); exception when Constraint_Error => Raised (156, 0); end;
      begin Vb := True; loop exit when Nb and then Nb; exit; end loop; No (157); exception when Constraint_Error => Raised (157, 0); end;
      begin Vb := True; K := (if Nb and then Nb then 4 else 4); No (158); exception when Constraint_Error => Raised (158, 0); end;
      begin Vb := True; Kb := Nb and then Nb;  No (159); exception when Constraint_Error => Raised (159, 0); end;
      begin Vb := True; Vb := Nb and then Nb; Vb := True; No (160); exception when Constraint_Error => Raised (160, 0); end;
      begin Vb := True; if Kb and then (Nb and then Nb) then null; end if; No (161); exception when Constraint_Error => Raised (161, 0); end;
      begin Vb := True; Kb := (for all I in 1 .. 1 => Nb and then Nb); No (162); exception when Constraint_Error => Raised (162, 0); end;
      begin Vb := True; if False then null; elsif Nb and then Nb then null; end if; No (163); exception when Constraint_Error => Raised (163, 0); end;
      begin Vb := True; pragma Assert (Nb and then Nb); No (164); exception when Constraint_Error => Raised (164, 0); end;
      begin Vb := True; case Boolean'(Nb and then Nb) is when True => null; when False => null; end case; No (165); exception when Constraint_Error => Raised (165, 0); end;
   T (166, B (False) and then B (Nb), False, 1);
   T (167, B (True) or else B (Nb), True, 1);
   T (168, Boolean'(Vb and then Vb), True, 0);
   T (169, N /= null and then N > 3, False, 0);
   T (170, N = null or else N > 3, True, 0);
   T (171, V /= null and then V > 3, True, 0);
   T (172, False and then Nb, False, 0);
   T (173, True or else Nb, True, 0);
      begin case N is when 1 .. 5 => null; when others => null; end case; No (174); exception when Constraint_Error => Raised (174, 0); end;
      begin K := (case N is when 1 .. 5 => 4, when others => 4); No (175); exception when Constraint_Error => Raised (175, 0); end;
      begin if Kb and then (case N is when 1 .. 5 => True, when others => False) then null; end if; No (176); exception when Constraint_Error => Raised (176, 0); end;
      begin case F (N) is when 1 .. 5 => null; when others => null; end case; No (177); exception when Constraint_Error => Raised (177, 1); end;
      begin K := (case F (N) is when 1 .. 5 => 4, when others => 4); No (178); exception when Constraint_Error => Raised (178, 1); end;
      begin if Kb and then (case F (N) is when 1 .. 5 => True, when others => False) then null; end if; No (179); exception when Constraint_Error => Raised (179, 1); end;
      begin case Vn is when 1 .. 5 => null; when others => null; end case; No (180); exception when Constraint_Error => Raised (180, 0); end;
   end P2;

   procedure P3 is
   begin
      begin K := (case Vn is when 1 .. 5 => 4, when others => 4); No (181); exception when Constraint_Error => Raised (181, 0); end;
      begin if Kb and then (case Vn is when 1 .. 5 => True, when others => False) then null; end if; No (182); exception when Constraint_Error => Raised (182, 0); end;
      begin case (N) is when 1 => null; when others => null; end case; No (183); exception when Constraint_Error => Raised (183, 0); end;
      begin K := (case (N) is when 1 => 4, when others => 4); No (184); exception when Constraint_Error => Raised (184, 0); end;
      begin if Kb and then (case (N) is when 1 => True, when others => False) then null; end if; No (185); exception when Constraint_Error => Raised (185, 0); end;
      begin case N + 1 is when 1 => null; when others => null; end case; No (186); exception when Constraint_Error => Raised (186, 0); end;
      begin K := (case N + 1 is when 1 => 4, when others => 4); No (187); exception when Constraint_Error => Raised (187, 0); end;
      begin if Kb and then (case N + 1 is when 1 => True, when others => False) then null; end if; No (188); exception when Constraint_Error => Raised (188, 0); end;
      begin case Ne is when Red => null; when others => null; end case; No (189); exception when Constraint_Error => Raised (189, 0); end;
      begin K := (case Ne is when Red => 4, when others => 4); No (190); exception when Constraint_Error => Raised (190, 0); end;
      begin if Kb and then (case Ne is when Red => True, when others => False) then null; end if; No (191); exception when Constraint_Error => Raised (191, 0); end;
      begin case Nb is when True => null; when others => null; end case; No (192); exception when Constraint_Error => Raised (192, 0); end;
      begin K := (case Nb is when True => 4, when others => 4); No (193); exception when Constraint_Error => Raised (193, 0); end;
      begin if Kb and then (case Nb is when True => True, when others => False) then null; end if; No (194); exception when Constraint_Error => Raised (194, 0); end;
      begin case Nd is when 3 => null; when others => null; end case; No (195); exception when Constraint_Error => Raised (195, 0); end;
      begin K := (case Nd is when 3 => 4, when others => 4); No (196); exception when Constraint_Error => Raised (196, 0); end;
      begin if Kb and then (case Nd is when 3 => True, when others => False) then null; end if; No (197); exception when Constraint_Error => Raised (197, 0); end;
      begin case B (Nb) is when False => null; when others => null; end case; No (198); exception when Constraint_Error => Raised (198, 1); end;
      begin K := (case B (Nb) is when False => 4, when others => 4); No (199); exception when Constraint_Error => Raised (199, 1); end;
      begin if Kb and then (case B (Nb) is when False => True, when others => False) then null; end if; No (200); exception when Constraint_Error => Raised (200, 1); end;
      begin case OI (N) is when 3 => null; when others => null; end case; No (201); exception when Constraint_Error => Raised (201, 0); end;
      begin K := (case OI (N) is when 3 => 4, when others => 4); No (202); exception when Constraint_Error => Raised (202, 0); end;
      begin if Kb and then (case OI (N) is when 3 => True, when others => False) then null; end if; No (203); exception when Constraint_Error => Raised (203, 0); end;
      begin case (if Kb then F (N) else 3) is when 3 => null; when others => null; end case; No (204); exception when Constraint_Error => Raised (204, 1); end;
      begin K := (case (if Kb then F (N) else 3) is when 3 => 4, when others => 4); No (205); exception when Constraint_Error => Raised (205, 1); end;
      begin if Kb and then (case (if Kb then F (N) else 3) is when 3 => True, when others => False) then null; end if; No (206); exception when Constraint_Error => Raised (206, 1); end;
      begin case Ns is when 1 .. 10 => null; end case; No (207); exception when Constraint_Error => Raised (207, 0); end;
      begin case Ns is when S => null; end case; No (208); exception when Constraint_Error => Raised (208, 0); end;
   T (209, (case V is when 1 .. 5 => True, when others => False), True, 0);
   T (210, (if N in null then True else (case N is when 1 => True, when others => False)), True, 0);
   T (211, N in null or else (case N is when 1 => True, when others => False), True, 0);
      begin case F (N) is when others => null; end case; No (212); exception when Constraint_Error => Raised (212, 1); end;
      begin K := (case F (N) is when others => 2); No (213); exception when Constraint_Error => Raised (213, 1); end;
      T (214, (case F (4) is when others => True), True, 1);
   end P3;

begin
   P0;
   P1;
   P2;
   P3;
   Put_Line (Bad'Image & " of" & Tot'Image);
end Opt_Case_Cond_Null;

--  TEST: run -gnatX0 -gnata
--  OUTPUT:  0 of 214

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  OUTPUT:  0 of 214

--  TEST: run -gnatX0 -gnata -gnatVa -gnato33
--  OUTPUT:  0 of 214
