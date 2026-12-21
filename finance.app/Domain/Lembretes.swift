//
//  Lembretes.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Foundation

nonisolated enum Lembretes {
    nonisolated enum Opcao: CaseIterable, Identifiable {
        case nenhum, umDiaAntes, noDia, personalizado
        
        var id: Self { self }
        
        var nome: String {
            switch self {
            case .nenhum: "Nenhum"
            case .umDiaAntes: "1 dia antes"
            case .noDia: "No dia"
            case .personalizado: "Personalizado"
            }
        }
    }
    
    nonisolated struct Pendente: Equatable {
        let id: String
        let descricao: String
        let valor: Decimal
        let vencimento: Date
        let lembrete: Date
    }
    
    static let hora = 9
    static let limite = 64
    
    static func data(para vencimento: Date, opcao: Opcao, calendario: Calendar) -> Date? {
        let deslocamento: Int
        
        switch opcao {
        case .umDiaAntes: deslocamento = -1
        case .noDia: deslocamento = 0
        case .nenhum, .personalizado: return nil
        }
        
        guard let dia = calendario.date(byAdding: .day,
                                        value: deslocamento,
                                        to: vencimento) else {
            return nil
        }
        
        return calendario.date(bySettingHour: hora,
                               minute: 0,
                               second: 0,
                               of: dia)
    }
    
    static func opcaoPadrao(para vencimento: Date, agora: Date, calendario: Calendar) -> Opcao {
        for opcao in [Opcao.umDiaAntes, .noDia] {
            if let quando = data(para: vencimento,
                                 opcao: opcao,
                                 calendario: calendario), quando > agora {
                return opcao
            }
        }
        
        return .nenhum
    }
    
    static func padrao(para vencimento: Date, agora: Date, calendario: Calendar) -> Date? {
        data(para: vencimento,
             opcao: opcaoPadrao(para: vencimento,
                                agora: agora,
                                calendario: calendario),
             calendario: calendario)
    }
    
    static func opcao(de lembrete: Date?, vencimento: Date, calendario: Calendar) -> Opcao {
        guard let lembrete else {
            return .nenhum
        }
        
        for opcao in [Opcao.umDiaAntes, .noDia]
                where data(para: vencimento,
                           opcao: opcao,
                           calendario: calendario) == lembrete {
            return opcao
        }
        
        return .personalizado
    }
    
    static func agenda(_ pendentes: some Sequence<Pendente>, agora: Date, limite: Int = limite) -> [Pendente] {
        Array(pendentes
            .filter {
                $0.lembrete > agora
            }
            .sorted {
                $0.lembrete < $1.lembrete
            }
            .prefix(limite)
        )
    }
}
