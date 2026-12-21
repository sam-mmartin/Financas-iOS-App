//
//  FormaPagamento.swift
//  finance.app
//
//  Created by Samuel on 30/10/26.
//
import Foundation

nonisolated enum FormaPagamento: String, Codable, Sendable, OpcaoExibivel {
    case dinheiro
    case pix
    case debito
    case credito
    case boleto
    case transferencia
    case outro
    
    var id: Self { self }
    
    var nome: String {
        switch self {
        case .dinheiro: "Dinheiro"
        case .pix: "PIX"
        case .debito: "Débito"
        case .credito: "Crédito"
        case .boleto: "Boleto"
        case .transferencia: "Transferência"
        case .outro: "Outro"
        }
    }
    
    var icone: String {
        switch self {
        case .dinheiro: "banknote"
        case .pix: "qrcode"
        case .debito: "creditcard"
        case .credito: "creditcard.fill"
        case .boleto: "barcode"
        case .transferencia: "arrow.left.arrow.right"
        case .outro: "ellipsis.circle"
        }
    }
}
