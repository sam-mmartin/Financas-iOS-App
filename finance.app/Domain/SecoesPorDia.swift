//
//  SecoesPorDia.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import Foundation

/// Um dia da lista e os itens dele, na ordem em que vieram.
nonisolated struct SecaoDoDia<Item>: Identifiable {
    let dia: Date
    var itens: [Item]
    
    var id: Date { dia }
}

/// Seções por dia, agrupadas em memória sobre o resultado do mês.
/// O `@Query(sectionBy:)` do iOS 27 só agrupa por uma String gravada no modelo,
/// o que obrigaria a guardar a data duas vezes.
nonisolated enum SecoesPorDia {
    /// Agrupa itens **já ordenados por data** (crescente ou decrescente):
    /// dias consecutivos viram uma seção, numa passada só.
    static func agrupar<Item>(_ itens: some Sequence<Item>,
                              calendario: Calendar = .current,
                              data: (Item) -> Date) -> [SecaoDoDia<Item>] {
        var secoes: [SecaoDoDia<Item>] = []
        
        for item in itens {
            let dia = calendario.startOfDay(for: data(item))
            
            if let ultima = secoes.indices.last, secoes[ultima].dia == dia {
                secoes[ultima].itens.append(item)
            } else {
                secoes.append(SecaoDoDia(dia: dia, itens: [item]))
            }
        }
        
        return secoes
    }
    
    /// "Hoje", "Ontem", "Amanhã" ou a data por extenso ("Segunda-feira, 9 de novembro").
    static func titulo(_ dia: Date,
                       hoje: Date = .now,
                       calendario: Calendar = .current,
                       locale: Locale = .current) -> String {
        let inicioDeHoje = calendario.startOfDay(for: hoje)
        let inicioDoDia = calendario.startOfDay(for: dia)
        let distancia = calendario.dateComponents([.day], from: inicioDeHoje, to: inicioDoDia).day
        
        switch distancia {
        case 0: return "Hoje"
        case -1: return "Ontem"
        case 1: return "Amanhã"
        default:
            let estilo = Date.FormatStyle(locale: locale,
                                          calendar: calendario,
                                          timeZone: calendario.timeZone)
                .weekday(.wide)
                .day()
                .month(.wide)
            let texto = dia.formatted(estilo)
            
            // Em português o dia da semana vem em minúscula; o título começa em maiúscula.
            return texto.prefix(1).uppercased() + texto.dropFirst()
        }
    }
}
