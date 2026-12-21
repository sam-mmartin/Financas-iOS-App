//
//  RegistroJuntavel.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation

/// Um item do backup que a sincronização sabe juntar.
nonisolated protocol RegistroJuntavel: Equatable, Sendable {
    var id: UUID { get }
    /// Como o item aparece nos avisos.
    var rotulo: String { get }
    
    /// Se a pessoa mudou o item desde a última sincronização.
    func foiEditado(desde original: Self) -> Bool
    static func juntar(_ escolha: inout Escolha<Self>) -> Self
}

nonisolated extension RegistroJuntavel {
    func foiEditado(desde original: Self) -> Bool {
        self != original
    }
}

nonisolated extension Backup.CategoriaSalva: RegistroJuntavel {
    var rotulo: String { "categoria “\(nome)”" }
    
    static func juntar(_ escolha: inout Escolha<Self>) -> Self {
        Self(id: escolha.local.id,
             nome: escolha.campo(\.nome),
             icone: escolha.campo(\.icone),
             orcamentoMensal: escolha.opcional(\.orcamentoMensal))
    }
}

nonisolated extension Backup.ContaSalva: RegistroJuntavel {
    var rotulo: String { "conta “\(nome)”" }
    
    static func juntar(_ escolha: inout Escolha<Self>) -> Self {
        Self(id: escolha.local.id,
             nome: escolha.campo(\.nome),
             tipo: escolha.campo(\.tipo),
             saldoInicial: escolha.campo(\.saldoInicial))
    }
}

nonisolated extension Backup.RecorrenciaSalva: RegistroJuntavel {
    /// O dia, o início e o fim andam juntos: o fim é calculado a partir do início, e
    /// misturar o início de um aparelho com o fim do outro mudaria o número de parcelas.
    private nonisolated struct Agenda: Equatable {
        let diaDoMes: Int
        let inicio: Date
        let fim: Date?
    }
    
    private var agenda: Agenda {
        Agenda(diaDoMes: diaDoMes, inicio: inicio, fim: fim)
    }
    
    var rotulo: String { "recorrência “\(descricao)”" }
    
    /// Gerar os lançamentos do mês não é uma edição. Se fosse, uma recorrência
    /// excluída num aparelho voltaria só porque o outro abriu no mês novo.
    func foiEditado(desde original: Self) -> Bool {
        var comparada = self
        comparada.ultimoMesGerado = original.ultimoMesGerado
        
        return comparada != original
    }
    
    static func juntar(_ escolha: inout Escolha<Self>) -> Self {
        let agenda = escolha.campo(\.agenda)
        
        // O mais recente dos dois: o mês já gerado num aparelho não é gerado de novo.
        let ultimoMes = [escolha.local.ultimoMesGerado, escolha.nuvem.ultimoMesGerado]
            .compactMap { $0 }
            .max()
        
        return Self(id: escolha.local.id,
                    descricao: escolha.campo(\.descricao),
                    valor: escolha.campo(\.valor),
                    formaPagamento: escolha.campo(\.formaPagamento),
                    diaDoMes: agenda.diaDoMes,
                    inicio: agenda.inicio,
                    fim: agenda.fim,
                    ultimoMesGerado: ultimoMes,
                    categoria: escolha.opcional(\.categoria),
                    conta: escolha.opcional(\.conta))
    }
}

nonisolated extension Backup.DespesaSalva: RegistroJuntavel {
    var rotulo: String { "despesa “\(descricao)”" }
    
    static func juntar(_ escolha: inout Escolha<Self>) -> Self {
        Self(id: escolha.local.id,
             descricao: escolha.campo(\.descricao),
             valor: escolha.campo(\.valor),
             data: escolha.campo(\.data),
             formaPagamento: escolha.campo(\.formaPagamento),
             dataPagamento: escolha.opcional(\.dataPagamento),
             lembrete: escolha.opcional(\.lembrete),
             local: escolha.opcional(\.local),
             categoria: escolha.opcional(\.categoria),
             recorrencia: escolha.opcional(\.recorrencia),
             conta: escolha.opcional(\.conta))
    }
}

nonisolated extension Backup.ReceitaSalva: RegistroJuntavel {
    var rotulo: String { "receita “\(descricao)”" }
    
    static func juntar(_ escolha: inout Escolha<Self>) -> Self {
        Self(id: escolha.local.id,
             descricao: escolha.campo(\.descricao),
             valor: escolha.campo(\.valor),
             data: escolha.campo(\.data),
             origem: escolha.campo(\.origem),
             dataRecebimento: escolha.opcional(\.dataRecebimento),
             conta: escolha.opcional(\.conta))
    }
}

nonisolated extension Backup.TransferenciaSalva: RegistroJuntavel {
    /// As duas contas andam juntas: escolher uma de cada lado poderia criar uma
    /// transferência de uma conta para ela mesma.
    private nonisolated struct Contas: Equatable {
        let origem: UUID
        let destino: UUID
    }
    
    private var contas: Contas {
        Contas(origem: origem, destino: destino)
    }
    
    var rotulo: String { "transferência de \(valor.decimal)" }
    
    static func juntar(_ escolha: inout Escolha<Self>) -> Self {
        let contas = escolha.campo(\.contas)
        
        return Self(id: escolha.local.id,
                    data: escolha.campo(\.data),
                    valor: escolha.campo(\.valor),
                    origem: contas.origem,
                    destino: contas.destino,
                    observacao: escolha.campo(\.observacao))
    }
}
