:- consult(variante).

cotizar(E, error(Id, Motivo)) :-
    E = embarque(Id, _, _, _, _, _, _),
    once(rechazo(E, Motivo)),
    !.
cotizar(E, ok(Id, C)) :-
    E = embarque(Id, _, _, _, _, _, _),
    \+ rechazo(E, _),
    calcular(E, C).

rechazo(embarque(_, Peso, _, _, _, _, _), peso_invalido) :-
    Peso =< 0.
rechazo(embarque(_, _, Dist, _, _, _, _), distancia_invalida) :-
    Dist =< 0.
rechazo(embarque(_, _, _, Tipo, _, _, _), tipo_desconocido) :-
    \+ recargo(Tipo, _, _).
rechazo(embarque(_, _, _, _, Puente, _, _), puente_desconocido) :-
    \+ cuota_puente(Puente, _).
rechazo(embarque(_, _, _, peligrosa, _, none, _), falta_numero_un).
rechazo(embarque(_, _, _, sobredimensionada, _, _, none), falta_permiso).
rechazo(embarque(_, Peso, _, Tipo, _, _, _), excede_peso_maximo) :-
    Tipo \== sobredimensionada,
    peso_maximo(Max),
    Peso > Max.

pct(Monto, P, R) :-
    R is (Monto * P + 50) // 100.

aplica_descuento(Peso) :-
    descuento(Umbral, _, a_partir_de),
    Peso >= Umbral.
aplica_descuento(Peso) :-
    descuento(Umbral, _, mas_de),
    Peso > Umbral.

monto_descuento(Peso, Bruto, D) :-
    aplica_descuento(Peso),
    !,
    descuento(_, P, _),
    pct(Bruto, P, D).
monto_descuento(_, _, 0).

valor_base(flete, Flete, _, Flete).
valor_base(subtotal, Flete, Cuota, Base) :-
    Base is Flete + Cuota.

calcular(embarque(_, Peso, Dist, Tipo, Puente, _, _), cotizacion(Bruto, Desc, Flete, Cuota, Recargo, Ajuste, Total)) :-
    tarifa_km(Tarifa),
    Bruto is Dist * Tarifa,
    monto_descuento(Peso, Bruto, Desc),
    Flete is Bruto - Desc,
    cuota_puente(Puente, Cuota),
    base_recargo(ModoBase),
    valor_base(ModoBase, Flete, Cuota, Base),
    recargo(Tipo, PctRecargo, Fija),
    pct(Base, PctRecargo, MontoPct),
    Recargo is MontoPct + Fija,
    Subtotal is Flete + Cuota + Recargo,
    minimo(Min),
    Total is max(Subtotal, Min),
    Ajuste is Total - Subtotal.

contar_cotizados([], 0).
contar_cotizados([ok(_, _) | R], N) :-
    !,
    contar_cotizados(R, N0),
    N is N0 + 1.
contar_cotizados([error(_, _) | R], N) :-
    contar_cotizados(R, N).

listar_rechazados([], []).
listar_rechazados([error(Id, Motivo) | R], [Id-Motivo | Resto]) :-
    !,
    listar_rechazados(R, Resto).
listar_rechazados([ok(_, _) | R], Resto) :-
    listar_rechazados(R, Resto).

sumar_totales([], 0).
sumar_totales([ok(_, cotizacion(_, _, _, _, _, _, T)) | R], Suma) :-
    !,
    sumar_totales(R, S0),
    Suma is S0 + T.
sumar_totales([error(_, _) | R], Suma) :-
    sumar_totales(R, Suma).

suma_puente([], [], _, 0).
suma_puente([embarque(_, _, _, _, P, _, _) | Es], [ok(_, cotizacion(_, _, _, _, _, _, T)) | Rs], P, Suma) :-
    !,
    suma_puente(Es, Rs, P, S0),
    Suma is S0 + T.
suma_puente([_ | Es], [_ | Rs], P, Suma) :-
    suma_puente(Es, Rs, P, Suma).

resumen(Embarques, resumen(Cotizados, Rechazados, Total, PorPuente)) :-
    maplist(cotizar, Embarques, Resultados),
    contar_cotizados(Resultados, Cotizados),
    listar_rechazados(Resultados, Rechazados),
    sumar_totales(Resultados, Total),
    findall(P-S, (cuota_puente(P, _), suma_puente(Embarques, Resultados, P, S)), PorPuente).
