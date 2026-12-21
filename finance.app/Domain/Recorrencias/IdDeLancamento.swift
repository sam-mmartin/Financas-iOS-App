//
//  IdDeLancamento.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import CryptoKit
import Foundation

/// O id do lançamento de uma recorrência num mês. É calculado, e não sorteado: o
/// iPhone e o Mac chegam ao mesmo id sem conversar, e a sincronização vê uma
/// despesa só, em vez de duas iguais.
nonisolated enum IdDeLancamento {
    static func daRecorrencia(_ recorrencia: UUID, em mes: Mes, calendario: Calendar) -> UUID {
        // Sempre o calendário gregoriano, para o texto ser igual nos dois aparelhos.
        var gregoriano = Calendar(identifier: .gregorian)
        gregoriano.timeZone = calendario.timeZone
        
        let partes = gregoriano.dateComponents([.year, .month], from: mes.referencia)
        let texto = "\(recorrencia.uuidString)|\(partes.year ?? 0)-\(partes.month ?? 0)"
        var bytes = Array(SHA256.hash(data: Data(texto.utf8)).prefix(16))
        
        // As marcas de um UUID versão 8 (conteúdo definido pelo app).
        bytes[6] = (bytes[6] & 0x0F) | 0x80
        bytes[8] = (bytes[8] & 0x3F) | 0x80
        
        return UUID(uuid: (bytes[0], bytes[1], bytes[2], bytes[3],
                           bytes[4], bytes[5], bytes[6], bytes[7],
                           bytes[8], bytes[9], bytes[10], bytes[11],
                           bytes[12], bytes[13], bytes[14], bytes[15]))
    }
}
