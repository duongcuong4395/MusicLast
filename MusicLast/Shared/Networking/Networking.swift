//
//  Networking.swift
//  MusicLast
//
//  Created by Macbook on 14/10/24.
//

import Foundation
import Alamofire

enum APIResult<T> {
    case Successs(T)
    case Failure(Error)
}

enum APIError: Error {
    case DataFail
    case DecodingError
    case requestError(AFError)
}

protocol HttpRouter {
    associatedtype responseDataType: Decodable
    var baseURL: String { get }
    var path: String { get }
    var menthod: HTTPMethod { get }
    var headers: HTTPHeaders? { get }
    var parameters: Parameters? { get }
    var body: Data? { get }
    
    func handleResponse(with data: Data?, error: AFError?) -> APIResult<responseDataType>
}

extension HttpRouter {
    func handleResponse(with data: Data?, error: AFError?) -> APIResult<responseDataType> {
        if let err = error {
            return .Failure(APIError.requestError(err))
        }
        
        guard let data = data else {
            return .Failure(APIError.DataFail)
        }
        
        do {
            let decoder = JSONDecoder()
            let result = try decoder.decode(responseDataType.self, from: data)
            return .Successs(result)
        } catch {
            print("Decoding", error)
            return .Failure(APIError.DecodingError)
        }
    }
}

class APIRequest<Router: HttpRouter> {
    let router: Router
    
    init(router: Router) {
        self.router = router
    }
    
    /// Sends the request. Cancelling the surrounding `Task` also cancels the network call.
    func callAPI() async throws -> Router.responseDataType {
        let url = try router.baseURL.asURL().appendingPathComponent(router.path)
        let response = await AF.request(url
                                        , method: router.menthod
                                        , parameters: router.parameters
                                        , headers: router.headers)
            .validate()
            .serializingData()
            .response
        try Task.checkCancellation()
        
        switch router.handleResponse(with: response.data, error: response.error) {
        case .Successs(let data):
            return data
        case .Failure(let error):
            throw error
        }
    }
}
