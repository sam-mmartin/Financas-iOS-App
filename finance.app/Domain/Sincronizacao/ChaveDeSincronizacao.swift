//
//  ChaveDeSincronizacao.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import CryptoKit
import Foundation

/// O segredo que abre o arquivo da nuvem. O primeiro aparelho sorteia; o outro
/// recebe o código, copiado ou digitado.
///
/// O código é sorteado, e não uma senha escolhida: uma senha curta poderia ser
/// descoberta por tentativa por quem tivesse o arquivo.
nonisolated struct ChaveDeSincronizacao: Equatable, Sendable {
    /// 16 bytes sorteados.
    let segredo: Data
    
    private static let bytes = 16
    /// Letras e números sem os que se confundem: não há I, L, O nem U.
    private static let alfabeto = Array("0123456789ABCDEFGHJKMNPQRSTVWXYZ")
    
    /// Uma chave nova.
    init() {
        segredo = SymmetricKey(size: .bits128).withUnsafeBytes { Data($0) }
    }
    
    init?(segredo: Data) {
        guard segredo.count == Self.bytes else {
            return nil
        }
        
        self.segredo = segredo
    }
    
    /// Do código digitado: aceita minúsculas, espaços e traços, e troca as letras que
    /// se confundem. `nil` se faltar ou sobrar algo, ou se houver um erro de digitação.
    init?(codigo: String) {
        let limpo = codigo.uppercased()
            .filter { $0.isLetter || $0.isNumber }
            .map { letra -> Character in
                switch letra {
                case "O": "0"
                case "I", "L": "1"
                default: letra
                }
            }
        
        let valores = limpo.compactMap { Self.alfabeto.firstIndex(of: $0) }
        
        guard valores.count == limpo.count,
              let chave = Self(segredo: Self.juntar(valores)),
              chave.valores == valores else {
            return nil
        }
        
        self = chave
    }
    
    /// Sete grupos de quatro: "7K2M-9QXA-...".
    var codigo: String {
        let letras = valores.map { Self.alfabeto[$0] }
        
        return stride(from: 0, to: letras.count, by: 4)
            .map { String(letras[$0..<min($0 + 4, letras.count)]) }
            .joined(separator: "-")
    }
    
    /// A chave da cifra, de 256 bits, derivada do segredo.
    var simetrica: SymmetricKey {
        HKDF<SHA256>.deriveKey(inputKeyMaterial: SymmetricKey(data: segredo),
                               info: Data("finance.app sincronizacao v1".utf8),
                               outputByteCount: 32)
    }
    
    // MARK: - Código
    
    /// O segredo em grupos de 5 bits (26 letras) mais 2 letras de conferência, que
    /// pegam um erro de digitação antes de tentar abrir o arquivo.
    private var valores: [Int] {
        let conferencia = Array(SHA256.hash(data: segredo))
        
        return Self.separar(segredo) + [Int(conferencia[0] & 31), Int(conferencia[1] & 31)]
    }
    
    private static func separar(_ dados: Data) -> [Int] {
        var valores: [Int] = []
        var acumulado = 0
        var bits = 0
        
        for byte in dados {
            acumulado = (acumulado << 8) | Int(byte)
            bits += 8
            
            while bits >= 5 {
                bits -= 5
                valores.append((acumulado >> bits) & 31)
            }
            
            acumulado &= (1 << bits) - 1
        }
        
        if bits > 0 {
            valores.append((acumulado << (5 - bits)) & 31)
        }
        
        return valores
    }
    
    /// O inverso de `separar`: lê só os 16 bytes do segredo e ignora a conferência,
    /// que é comparada depois.
    private static func juntar(_ valores: [Int]) -> Data {
        var dados = Data()
        var acumulado = 0
        var bits = 0
        
        for valor in valores where dados.count < bytes {
            acumulado = (acumulado << 5) | valor
            bits += 5
            
            if bits >= 8 {
                bits -= 8
                dados.append(UInt8((acumulado >> bits) & 0xFF))
                acumulado &= (1 << bits) - 1
            }
        }
        
        return dados
    }
}
