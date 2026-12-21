//
//  Chaveiro.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation
import Security

/// Os segredos da sincronização, no Chaveiro do sistema.
nonisolated struct Chaveiro: Sendable {
    nonisolated enum Item: String, Sendable {
        case chaveDeSincronizacao
        case acessoDropbox
    }
    
    nonisolated struct Erro: Error, Equatable {
        let status: OSStatus
    }
    
    let servico: String
    
    static let doApp = Chaveiro(servico: "com.sam.finance-app.sincronizacao")
    
    /// `nil` quando o item não existe.
    func ler(_ item: Item) throws -> Data? {
        var busca = busca(item)
        busca[kSecReturnData] = true
        busca[kSecMatchLimit] = kSecMatchLimitOne
        
        var resultado: CFTypeRef?
        let status = SecItemCopyMatching(busca as CFDictionary, &resultado)
        
        switch status {
        case errSecSuccess: return resultado as? Data
        case errSecItemNotFound: return nil
        default: throw Erro(status: status)
        }
    }
    
    /// Cria ou substitui.
    func guardar(_ dados: Data, em item: Item) throws {
        let atualizacao = SecItemUpdate(busca(item) as CFDictionary,
                                        [kSecValueData: dados] as CFDictionary)
        
        guard atualizacao == errSecItemNotFound else {
            return try conferir(atualizacao)
        }
        
        var novo = busca(item)
        novo[kSecValueData] = dados
        // Só neste aparelho, e legível depois do primeiro desbloqueio.
        novo[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        
        try conferir(SecItemAdd(novo as CFDictionary, nil))
    }
    
    /// Não reclama se o item não existe.
    func apagar(_ item: Item) throws {
        let status = SecItemDelete(busca(item) as CFDictionary)
        
        if status != errSecItemNotFound {
            try conferir(status)
        }
    }
    
    private func busca(_ item: Item) -> [CFString: Any] {
        [kSecClass: kSecClassGenericPassword,
         kSecAttrService: servico,
         kSecAttrAccount: item.rawValue]
    }
    
    private func conferir(_ status: OSStatus) throws {
        guard status == errSecSuccess else {
            throw Erro(status: status)
        }
    }
}

nonisolated extension Chaveiro.Erro: LocalizedError {
    var errorDescription: String? {
        let detalhe = SecCopyErrorMessageString(status, nil) as String? ?? "erro \(status)"
        
        return "Não foi possível usar o Chaveiro: \(detalhe)"
    }
}
