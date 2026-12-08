--  Review 8 corpus program (tools/review8/c/src/e33_shapes.adb), ported as a
--  test (review 9): built and run with and without -gnata -gnatVa.

--  Shapes as discriminated (variant) records with optional parts: a
--  group shape holds an optional list of members, each shape has an
--  optional style and an optional label record; a polygon holds an
--  optional chain of points. Operations: area, bounding box, translate
--  (in place, recursively through groups), restyle, flatten groups,
--  replace a member, change a shape's kind by whole-object assignment.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus3_E33_Shapes is

   type Kind is (Circle, Rect, Poly, Group);

   type Point is record
      X, Y : Integer;
      Next : null or Point;
   end record;
   subtype Points is null or Point;

   type Style is record
      Color : Character;
      Width : Positive := 1;
   end record;

   type Label is record
      Text : String (1 .. 4);
      Dx   : Integer := 0;
   end record;

   type Shape;
   type Member is record
      Item : null or Shape;
      Next : null or Member;
   end record;
   subtype Members is null or Member;

   type Shape (K : Kind := Circle) is record
      X, Y  : Integer := 0;
      Look  : null or Style;
      Tag   : null or Label;
      case K is
         when Circle =>
            R : Natural := 1;
         when Rect =>
            W, H : Natural := 1;
         when Poly =>
            Vertices : Points;
         when Group =>
            Parts : Members;
      end case;
   end record;

   function Poly_Area2 (P : Points) return Integer is
      --  shoelace formula, twice the area, closing back to the first
      Sum  : Integer := 0;
      Cur  : Points := P;
      Prev : Points;
   begin
      if P = null then
         return 0;
      end if;
      while Cur /= null loop
         if Prev /= null then
            Sum := Sum + Prev.X * Cur.Y - Cur.X * Prev.Y;
         end if;
         Prev := Cur;
         Prev.Next := null;
         Cur := Cur.Next;
      end loop;
      Sum := Sum + Prev.X * P.Y - P.X * Prev.Y;
      return abs Sum;
   end Poly_Area2;

   function Area (S : Shape) return Integer;

   function Members_Area (M : Members) return Integer is
     (if M = null then 0 else Area (M.Item) + Members_Area (M.Next));

   function Area (S : Shape) return Integer is
   begin
      case S.K is
         when Circle => return 3 * S.R * S.R;
         when Rect   => return S.W * S.H;
         when Poly   => return Poly_Area2 (S.Vertices) / 2;
         when Group  => return Members_Area (S.Parts);
      end case;
   end Area;

   procedure Move_Points (P : in out Points; Dx, Dy : Integer) is
   begin
      if P /= null then
         P.X := P.X + Dx;
         P.Y := P.Y + Dy;
         Move_Points (P.Next, Dx, Dy);
      end if;
   end Move_Points;

   procedure Translate (S : in out Shape; Dx, Dy : Integer);

   procedure Translate_All (M : in out Members; Dx, Dy : Integer) is
   begin
      if M /= null then
         Translate (M.Item, Dx, Dy);
         Translate_All (M.Next, Dx, Dy);
      end if;
   end Translate_All;

   procedure Translate (S : in out Shape; Dx, Dy : Integer) is
   begin
      S.X := S.X + Dx;
      S.Y := S.Y + Dy;
      --  (W5: S.Vertices / S.Parts cannot be passed by reference, both
      --  modes; copy in and out, see repro/e33_w5_recursive_variant.adb)
      case S.K is
         when Poly  =>
            declare
               V : Points := S.Vertices;
            begin
               Move_Points (V, Dx, Dy);
               S.Vertices := V;
            end;
         when Group =>
            declare
               M : Members := S.Parts;
            begin
               Translate_All (M, Dx, Dy);
               S.Parts := M;
            end;
         when others => null;
      end case;
   end Translate;

   procedure Restyle (S : in out Shape; C : Character) is
   begin
      if S.Look = null then
         S.Look := Style'(Color => C, Width => 1);
      else
         S.Look.Color := C;
         S.Look.Width := S.Look.Width + 1;
      end if;
      if S.K = Group then
         declare
            Cur : Members := S.Parts;
            N   : Natural := 0;
         begin
            while Cur /= null loop
               N := N + 1;
               Cur := Cur.Next;
            end loop;
            for I in 1 .. N loop
               declare
                  procedure Nth (M : in out Members; J : Positive) is
                  begin
                     if J = 1 then
                        Restyle (M.Item, C);
                     else
                        Nth (M.Next, J - 1);
                     end if;
                  end Nth;
                  M : Members := S.Parts;   --  W5 workaround (copy)
               begin
                  Nth (M, I);
                  S.Parts := M;
               end;
            end loop;
         end;
      end if;
   end Restyle;

   procedure Add (G : in out Shape; S : Shape) is
   begin
      G.Parts := Member'(Item => S, Next => G.Parts);
   end Add;

   function Count (S : Shape) return Natural is
      N   : Natural := 1;
      Cur : Members;
   begin
      if S.K = Group then
         Cur := S.Parts;
         while Cur /= null loop
            N := N + Count (Cur.Item);
            Cur := Cur.Next;
         end loop;
      end if;
      return N;
   end Count;

   procedure Flatten (S : Shape; Into : in out Members) is
      Cur : Members;
   begin
      if S.K = Group then
         Cur := S.Parts;
         while Cur /= null loop
            Flatten (Cur.Item, Into);
            Cur := Cur.Next;
         end loop;
      else
         Into := Member'(Item => S, Next => Into);
      end if;
   end Flatten;

   procedure Describe (S : Shape; Indent : Natural := 0) is
      Cur : Members;
   begin
      Put ((1 .. Indent => ' ') & S.K'Image & " at" & S.X'Image & S.Y'Image &
           " area" & Area (S)'Image);
      if S.Look /= null then
         Put (" style " & S.Look.Color & S.Look.Width'Image);
      end if;
      if S.Tag /= null then
         Put (" [" & S.Tag.Text & "]");
      end if;
      New_Line;
      if S.K = Group then
         Cur := S.Parts;
         while Cur /= null loop
            Describe (Cur.Item, Indent + 2);
            Cur := Cur.Next;
         end loop;
      end if;
   end Describe;

   Tri : constant Shape :=
     (K => Poly, X => 0, Y => 0, Look => null, Tag => Label'("tri ", 0),
      Vertices => Point'(0, 0, Point'(4, 0, Point'(0, 3, null))));
   Scene : Shape (Group);
   Sub   : Shape (Group);
   Flat  : Members;
   Var   : Shape;   --  unconstrained, mutable
begin
   Add (Sub, (K => Circle, X => 1, Y => 1, R => 2, others => <>));
   Add (Sub, (K => Rect, X => 5, Y => 5, W => 3, H => 4, Look => null,
              Tag => Label'("box ", 1)));
   Add (Scene, Tri);
   Add (Scene, Sub);
   Add (Scene, (K => Rect, X => -2, Y => 0, W => 10, H => 1,
                Look => Style'('r', 2), Tag => null));
   Describe (Scene);
   Put_Line ("count" & Count (Scene)'Image & " total area" &
             Area (Scene)'Image);

   Translate (Scene, 10, -10);
   Restyle (Scene, 'g');
   Describe (Scene);

   Flatten (Scene, Flat);
   declare
      Cur : Members := Flat;
      N   : Natural := 0;
   begin
      while Cur /= null loop
         N := N + 1;
         Cur := Cur.Next;
      end loop;
      Put_Line ("flat members" & N'Image & " area" &
                Members_Area (Flat)'Image);
   end;

   --  replace the second member of the scene by a circle
   Scene.Parts.Next.Item := Shape'(K => Circle, X => 0, Y => 0, R => 5,
                                   Look => null, Tag => null);
   Describe (Scene);

   --  change the kind of a mutable shape by whole assignment
   Var := Tri;
   Put_Line ("var " & Var.K'Image & Area (Var)'Image);
   Var := Scene.Parts.Item;
   Put_Line ("var " & Var.K'Image & Area (Var)'Image);
   Var := Scene;
   Put_Line ("var " & Var.K'Image & Area (Var)'Image & Count (Var)'Image);
   Var := (K => Rect, W => 2, H => 2, others => <>);
   Put_Line ("var " & Var.K'Image & Area (Var)'Image);
   Put_Line ("scene unchanged area" & Area (Scene)'Image);
end Opt_Corpus3_E33_Shapes;

--  TEST: run -gnatX0 -gnatwJ
--  OUTPUT: GROUP at 0 0 area 40
--  OUTPUT:   RECT at-2 0 area 10 style r 2
--  OUTPUT:   GROUP at 0 0 area 24
--  OUTPUT:     RECT at 5 5 area 12 [box ]
--  OUTPUT:     CIRCLE at 1 1 area 12
--  OUTPUT:   POLY at 0 0 area 6 [tri ]
--  OUTPUT: count 6 total area 40
--  OUTPUT: GROUP at 10-10 area 40 style g 1
--  OUTPUT:   RECT at 8-10 area 10 style g 3
--  OUTPUT:   GROUP at 10-10 area 24 style g 1
--  OUTPUT:     RECT at 15-5 area 12 style g 1 [box ]
--  OUTPUT:     CIRCLE at 11-9 area 12 style g 1
--  OUTPUT:   POLY at 10-10 area 6 style g 1 [tri ]
--  OUTPUT: flat members 4 area 40
--  OUTPUT: GROUP at 10-10 area 91 style g 1
--  OUTPUT:   RECT at 8-10 area 10 style g 3
--  OUTPUT:   CIRCLE at 0 0 area 75
--  OUTPUT:   POLY at 10-10 area 6 style g 1 [tri ]
--  OUTPUT: var POLY 6
--  OUTPUT: var RECT 10
--  OUTPUT: var GROUP 91 4
--  OUTPUT: var RECT 4
--  OUTPUT: scene unchanged area 91

--  TEST: run -gnatX0 -gnatwJ -gnata -gnatVa
--  OUTPUT: GROUP at 0 0 area 40
--  OUTPUT:   RECT at-2 0 area 10 style r 2
--  OUTPUT:   GROUP at 0 0 area 24
--  OUTPUT:     RECT at 5 5 area 12 [box ]
--  OUTPUT:     CIRCLE at 1 1 area 12
--  OUTPUT:   POLY at 0 0 area 6 [tri ]
--  OUTPUT: count 6 total area 40
--  OUTPUT: GROUP at 10-10 area 40 style g 1
--  OUTPUT:   RECT at 8-10 area 10 style g 3
--  OUTPUT:   GROUP at 10-10 area 24 style g 1
--  OUTPUT:     RECT at 15-5 area 12 style g 1 [box ]
--  OUTPUT:     CIRCLE at 11-9 area 12 style g 1
--  OUTPUT:   POLY at 10-10 area 6 style g 1 [tri ]
--  OUTPUT: flat members 4 area 40
--  OUTPUT: GROUP at 10-10 area 91 style g 1
--  OUTPUT:   RECT at 8-10 area 10 style g 3
--  OUTPUT:   CIRCLE at 0 0 area 75
--  OUTPUT:   POLY at 10-10 area 6 style g 1 [tri ]
--  OUTPUT: var POLY 6
--  OUTPUT: var RECT 10
--  OUTPUT: var GROUP 91 4
--  OUTPUT: var RECT 4
--  OUTPUT: scene unchanged area 91
