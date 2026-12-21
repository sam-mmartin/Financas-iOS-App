//
//  FormaPagamento+AppEnum.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import AppIntents

nonisolated extension FormaPagamento: AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Forma de pagamento"
    
    static let caseDisplayRepresentations: [FormaPagamento : DisplayRepresentation] = [
        .dinheiro: DisplayRepresentation(title: "Dinheiro", image: .init(systemName: "banknote")),
        .pix: DisplayRepresentation(title: "PIX", image: .init(systemName: "qrcode")),
        .debito: DisplayRepresentation(title: "Débito", image: .init(systemName: "creditcard")),
        .credito: DisplayRepresentation(title: "Crédito", image: .init(systemName: "creditcard.fill")),
        .boleto: DisplayRepresentation(title: "Boleto", image: .init(systemName: "barcode")),
        .transferencia: DisplayRepresentation(title: "Transferência", image: .init(systemName: "arrow.left.arrow.right")),
        .outro: DisplayRepresentation(title: "Outro", image: .init(systemName: "ellipsis.circle")),
    ]
}
