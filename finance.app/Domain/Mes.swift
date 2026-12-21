//
//  Mes.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation

nonisolated struct Mes: Hashable {
    let inicio: Date
    let fim: Date
    private let calendario: Calendar
    
    init(contendo data: Date = .now, calendario: Calendar = .current) {
        let intervalo = calendario.dateInterval(of: .month, for: data)!
        self.inicio = intervalo.start
        self.fim = intervalo.end
        self.calendario = calendario
    }
    
    /// Meio-dia do dia 1: a data que representa o mês quando ele é gravado.
    /// Lida em outro fuso (até 12 h de diferença), continua dentro do mesmo mês;
    /// o `inicio`, à meia-noite, cairia no mês anterior num fuso a oeste.
    var referencia: Date {
        inicio.addingTimeInterval(12 * 60 * 60)
    }
    
    var anterior: Mes {
        Mes(contendo: calendario.date(byAdding: .day, value: -1, to: inicio)!,
            calendario: calendario)
    }
    
    var seguinte: Mes {
        Mes(contendo: fim, calendario: calendario)
    }
    
    func contem(_ data: Date) -> Bool {
        data >= inicio && data < fim
    }
    
    func dataSugerida(hoje: Date = .now) -> Date {
        contem(hoje) ? hoje : referencia
    }
    
    static func aoVoltar(exibido: Mes, correnteAntes: Mes, correnteAgora: Mes) -> Mes {
        exibido.inicio == correnteAntes.inicio ? correnteAgora : exibido
    }
}
