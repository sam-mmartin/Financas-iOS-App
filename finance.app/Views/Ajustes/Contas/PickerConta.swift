//
//  PickerConta.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import SwiftUI

/// O seletor de conta dos formulários. Some quando não há contas cadastradas.
/// As contas vêm de quem chama, que ja as consultas.
struct PickerConta: View {
    @Binding private var conta: Conta?
    private let contas: [Conta]
    
    init(conta: Binding<Conta?>, contas: [Conta]) {
        _conta = conta
        self.contas = contas
    }
    
    var body: some View {
        if !contas.isEmpty {
            Picker("Conta", selection: $conta) {
                Text("Sem conta").tag(Conta?.none)
                
                ForEach(contas) { opcao in
                    Label(Self.rotulo(opcao, em: contas), systemImage: opcao.tipo.icone)
                        .tag(Optional(opcao))
                }
            }
        }
    }
    
    /// O nome da conta; com o tipo junto quando outra conta tem o mesmo nome.
    static func rotulo(_ conta: Conta, em contas: [Conta]) -> String {
        let chave = NomeCategoria.chave(conta.nome)
        let repetido = contas.contains {
            $0 !== conta && NomeCategoria.chave($0.nome) == chave
        }
        
        return repetido ? "\(conta.nome) · \(conta.tipo.nome)" : conta.nome
    }
}
