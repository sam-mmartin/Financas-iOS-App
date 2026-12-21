//
//  Transferencia.swift
//  finance.app
//
//  Created by Samuel on 20/12/26.
//
import Foundation
import SwiftData

/// Dinheiro que passa de uma conta para outra. Não é receita nem despesa: fica
/// fora dos totais do mês e só mexe no saldo das duas contas. É registrada
/// quando já aconteceu, então conta no saldo atual na própria data.
///
/// Guarda os ids das contas em vez de relações, para que `Conta` não mude de
/// forma (o que obrigaria a congelar toda a V2). Ao excluir uma conta, as
/// transferências dela são apagadas junto.
@Model
final class Transferencia {
    #Index<Transferencia>([\.data])
    
    var id: UUID = UUID()
    var data: Date = Date.now
    var valor: Decimal = 0
    var origemID: UUID = UUID()
    var destinoID: UUID = UUID()
    var observacao: String = ""
    
    init(id: UUID = UUID(), data: Date, valor: Decimal, origemID: UUID, destinoID: UUID, observacao: String = "") {
        self.id = id
        self.data = data
        self.valor = valor
        self.origemID = origemID
        self.destinoID = destinoID
        self.observacao = observacao
    }
    
    /// Se o dinheiro entrou ou saiu da conta. `nil` quando ela não participa.
    func sentido(para conta: Conta) -> Sentido? {
        if conta.id == origemID { return .saida }
        if conta.id == destinoID { return .entrada }
        return nil
    }
    
    enum Sentido: Equatable, Sendable {
        case entrada
        case saida
    }
}
