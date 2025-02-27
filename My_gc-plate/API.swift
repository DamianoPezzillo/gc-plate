//
//  API.swift
//  My_gc-plate
//
//  Created by Studenti on 27/02/25.
//

import Foundation
import Alamofire

class API {
    static let shared = API()
    let baseURL = "" // to be determined
    
    // user cars getter
    func getMyCars(completion: @escaping (Result<[Car], Error>) -> Void) {
        let url = "\(baseURL)/myCars/"
        
        AF.request(url, method: .get)
            .validate()
            .responseDecodable(of: [Car].self) { response in
                switch response.result {
                case .success(let cars):
                    print("getMyCars success, user's cars: \(cars)")
                    completion(.success(cars))
                case .failure(let error):
                    completion(.failure(error))
                }
            }
    }
    
    func registerCar(plate: String, completion: @escaping (Result<String, Error>) -> Void) {
        let url = "\(baseURL)/myCars/\(plate)"
        
        AF.request(url, method: .put)
            .validate()
            .response { response in
                switch response.response?.statusCode {
                case 200:
                    completion(.success("Car successfully added or already exists"))
                case 201:
                    completion(.success("Car added for the first time"))
                case 500:
                    completion(.failure(NSError(domain: "", code: 500, userInfo: [NSLocalizedDescriptionKey: "Internal server error"])))
                default:
                    completion(.failure(NSError(domain: "", code: response.response?.statusCode ?? 0, userInfo: [NSLocalizedDescriptionKey: "Unexpected error"])))
                }
            }
    }
    
    func removeCar(plate: String, completion: @escaping (Result<String, Error>) -> Void) {
        let url = "\(baseURL)/myCars/\(plate)"
        
        AF.request(url, method: .delete)
            .validate()
            .response { response in
                switch response.response?.statusCode {
                case 200:
                    completion(.success("Car removed successfully"))
                case 404:
                    completion(.failure(NSError(domain: "", code: 404, userInfo: [NSLocalizedDescriptionKey: "Car not found in user's list"])))
                case 500:
                    completion(.failure(NSError(domain: "", code: 500, userInfo: [NSLocalizedDescriptionKey: "Internal server error"])))
                default:
                    completion(.failure(NSError(domain: "", code: response.response?.statusCode ?? 0, userInfo: [NSLocalizedDescriptionKey: "Unexpected error"])))
                }
            }
    }

    func getCurrentCar(completion: @escaping (Result<Car, Error>) -> Void) {
        let url = "\(baseURL)/myCars/currentCar"
        
        AF.request(url, method: .get)
            .validate()
            .responseDecodable(of: Car.self) { response in
                switch response.result {
                case .success(let car):
                    completion(.success(car))
                case .failure(let error):
                    completion(.failure(error))
                }
            }
    }

    func setCurrentCar(plate: String, completion: @escaping (Result<String, Error>) -> Void) {
        let url = "\(baseURL)/myCars/currentCar"
        let parameters: [String: Any] = ["plate": plate]
        
        AF.request(url, method: .put, parameters: parameters, encoding: JSONEncoding.default)
            .validate()
            .response { response in
                switch response.response?.statusCode {
                case 200:
                    completion(.success("Current car updated successfully"))
                case 400:
                    completion(.failure(NSError(domain: "", code: 400, userInfo: [NSLocalizedDescriptionKey: "The car is not registered under the user's ownership"])))
                case 500:
                    completion(.failure(NSError(domain: "", code: 500, userInfo: [NSLocalizedDescriptionKey: "Internal server error"])))
                default:
                    completion(.failure(NSError(domain: "", code: response.response?.statusCode ?? 0, userInfo: [NSLocalizedDescriptionKey: "Unexpected error"])))
                }
            }
    }

    func createBlockingRelationship(blockingCar: String, blockedCar: String, completion: @escaping (Result<String, Error>) -> Void) {
        let url = "\(baseURL)/blockingRelationships"
        let parameters: [String: Any] = [
            "blockingCar": blockingCar,
            "blockedCar": blockedCar
        ]
        
        AF.request(url, method: .post, parameters: parameters, encoding: JSONEncoding.default)
            .validate()
            .response { response in
                switch response.response?.statusCode {
                case 201:
                    completion(.success("Blocking relationship created successfully"))
                case 500:
                    completion(.failure(NSError(domain: "", code: 500, userInfo: [NSLocalizedDescriptionKey: "Internal server error"])))
                default:
                    completion(.failure(NSError(domain: "", code: response.response?.statusCode ?? 0, userInfo: [NSLocalizedDescriptionKey: "Unexpected error"])))
                }
            }
    }

    func getAllBlockingRelationships(completion: @escaping (Result<[BlockingRelationship], Error>) -> Void) {
        let url = "\(baseURL)/blockingRelationships"
        
        AF.request(url, method: .get)
            .validate()
            .responseDecodable(of: [BlockingRelationship].self) { response in
                switch response.result {
                case .success(let relationships):
                    completion(.success(relationships))
                case .failure(let error):
                    completion(.failure(error))
                }
            }
    }

    func resolveBlockingRelationship(id: String, completion: @escaping (Result<String, Error>) -> Void) {
        let url = "\(baseURL)/blockingRelationships/\(id)"
        
        AF.request(url, method: .delete)
            .validate()
            .response { response in
                switch response.response?.statusCode {
                case 200:
                    completion(.success("Blocking relationship resolved"))
                case 500:
                    completion(.failure(NSError(domain: "", code: 500, userInfo: [NSLocalizedDescriptionKey: "Internal server error"])))
                default:
                    completion(.failure(NSError(domain: "", code: response.response?.statusCode ?? 0, userInfo: [NSLocalizedDescriptionKey: "Unexpected error"])))
                }
            }
    }

    func requestRelease(blockingCar: String, blockedCar: String, completion: @escaping (Result<String, Error>) -> Void) {
        let url = "\(baseURL)/releaseRequests"
        let parameters: [String: Any] = [
            "blockingCar": blockingCar,
            "blockedCar": blockedCar
        ]
        
        AF.request(url, method: .post, parameters: parameters, encoding: JSONEncoding.default)
            .validate()
            .response { response in
                switch response.response?.statusCode {
                case 201:
                    completion(.success("Release request sent successfully"))
                case 500:
                    completion(.failure(NSError(domain: "", code: 500, userInfo: [NSLocalizedDescriptionKey: "Internal server error"])))
                default:
                    completion(.failure(NSError(domain: "", code: response.response?.statusCode ?? 0, userInfo: [NSLocalizedDescriptionKey: "Unexpected error"])))
                }
            }
    }

    func setReleaseTime(blockedCar: String, releaseTime: String, completion: @escaping (Result<String, Error>) -> Void) {
        let url = "\(baseURL)/releaseTime"
        let parameters: [String: Any] = [
            "blockedCar": blockedCar,
            "releaseTime": releaseTime
        ]
        
        AF.request(url, method: .put, parameters: parameters, encoding: JSONEncoding.default)
            .validate()
            .response { response in
                switch response.response?.statusCode {
                case 200:
                    completion(.success("Release time updated successfully"))
                case 500:
                    completion(.failure(NSError(domain: "", code: 500, userInfo: [NSLocalizedDescriptionKey: "Internal server error"])))
                default:
                    completion(.failure(NSError(domain: "", code: response.response?.statusCode ?? 0, userInfo: [NSLocalizedDescriptionKey: "Unexpected error"])))
                }
            }
    }



    
}
