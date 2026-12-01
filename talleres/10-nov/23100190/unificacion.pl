requiere(peligrosa, numero_un).
requiere(sobredimensionada, permiso).

mismo_puente(embarque(_, _, _, P, _), embarque(_, _, _, P, _)).

falta(embarque(_, _, Tipo, _, Docs), Doc) :-
    requiere(Tipo, Doc),
    \+ member(Doc, Docs).

aplica_descuento(Peso, descuento(Umbral, _, a_partir_de)) :-
    Peso >= Umbral.
aplica_descuento(Peso, descuento(Umbral, _, mas_de)) :-
    Peso > Umbral.
