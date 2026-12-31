with Ada.Text_IO; use Ada.Text_IO;
package body Opt_Inherit_H is
   function Mk (K : Integer) return Rec is (K, To_Unbounded_String (", heap"
      & K'Image));
   function Img (X : null or Rec) return String is (if X = null then " null"
      else X.K'Image & To_String (X.S));
   procedure Show (X : null or Rec) is begin Put_Line ("rec" & Img (X)); end;
   procedure Inc (X : in out null or Rec; By : Integer := 1) is
   begin if X = null then X := Mk (By); else X.K := X.K + By; end if; end;
   procedure Set (X : out null or Rec; K : Integer) is
   begin if K < 0 then X := null; else X := Mk (K); end if; end;
   function Get (K : Integer) return null or Rec is
   begin if K < 0 then return null; else return Mk (K); end if; end;
   function Next (X : null or Rec) return null or Rec is
   begin if X = null then return Mk (0); else return Mk (X.K + 1); end if; end;
   function Bump (X : in out null or Rec) return null or Rec is
   begin Inc (X); return X; end;
   procedure Def (X : null or Rec := null; Y : null or Rec := Mk (5);
   Z : Rec := Mk (7)) is
   begin Put_Line ("def" & Img (X) & Img (Y) & Img (Z)); end;
   procedure Two (X, Y : in out null or Rec) is
      T : null or Rec := X;
   begin X := Y; Y := T; end;
   procedure Acc (X : access OR1) is begin Inc (X.all); end;
   function "+" (L, R : null or Rec) return null or Rec is
     (if L = null then R elsif R = null then L else Mk (L.K + R.K));
   procedure Show (X : null or Arr) is
   begin
      if X = null then Put_Line ("arr null"); return; end if;
      Put ("arr"); for E of Arr'(X) loop Put (E'Image); end loop; New_Line;
   end;
   procedure Set (X : in out null or Arr; K : Integer) is
   begin if K < 0 then X := null; else X := (3 .. K => K); end if; end;
   function Get (K : Integer) return null or Arr is
   begin if K < 0 then return null; else return Arr'(2 .. K => K); end if; end;
   procedure Mix (X : Arr; Y : in out null or Arr) is
   begin if Y = null then Y := X; else Y (Y'First) := X (X'First); end if; end;
   function Mk (K : Integer) return Priv is ((others => K));
   function Val (X : Priv) return Integer is (X (2));
   procedure Show (X : null or Priv) is
   begin if X = null then Put_Line ("priv null");
   else Put_Line ("priv" & Val (X)'Image); end if; end;
   procedure Set (X : in out null or Priv; K : Integer) is
   begin if K < 0 then X := null; else X := Mk (K); end if; end;
   function Get (K : Integer) return null or Priv is
   begin if K < 0 then return null; else return Priv'(Mk (K)); end if; end;
   procedure Show (X : null or Priv2) is
   begin if X = null then Put_Line ("priv2 null");
   else Put_Line ("priv2 " & To_String (X.S)); end if; end;
   procedure Set (X : in out null or Priv2; K : Integer) is
   begin if K < 0 then X := null;
   else X := Priv2'(S => To_Unbounded_String ("a string that is long enough"
      & K'Image)); end if; end;
   function Get (K : Integer) return null or Priv2 is
   begin if K < 0 then return null;
   else return Priv2'(S => To_Unbounded_String
      ("a string that is long enough" & K'Image)); end if; end;
end Opt_Inherit_H;
