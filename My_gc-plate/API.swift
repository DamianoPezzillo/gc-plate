import Foundation
import Alamofire

class API {
    static let shared = API()
    let baseURL = "https://60b0ccc6-9ed1-4c20-ab0b-e80b6e451f97.mock.pstmn.io" // to be determined
    
    func getUsers(completion: @escaping (Result<[User], Error>) -> Void) {
        let url = "\(baseURL)/users"
        
        AF.request(url, method: .get)
            .validate()
            .responseDecodable(of: [User].self) { response in
                switch response.result {
                case .success(let users):
                    completion(.success(users))
                case .failure(let error):
                    completion(.failure(error))
                }
            }
    }

    func createUser(completion: @escaping (Result<String, Error>) -> Void) {
        let url = "\(baseURL)/users"
        
        AF.request(url, method: .post)
            .validate()
            .responseDecodable(of: [String: String].self) { response in
                switch response.result {
                case .success(let data):
                    if let userId = data["userId"] {
                        completion(.success(userId))
                    } else {
                        completion(.failure(NSError(domain: "", code: 0, userInfo: [NSLocalizedDescriptionKey: "Invalid response"])))
                    }
                case .failure(let error):
                    completion(.failure(error))
                }
            }
    }
    
    func getUserCars(userId: String, completion: @escaping (Result<[Car], Error>) -> Void) {
        let url = "\(baseURL)/users/\(userId)/cars"
        
        AF.request(url, method: .get)
            .validate()
            .responseDecodable(of: [Car].self) { response in
                switch response.result {
                case .success(let cars):
                    completion(.success(cars))
                case .failure(let error):
                    completion(.failure(error))
                }
            }
    }

    func registerCar(userId: String, plate: String, completion: @escaping (Result<String, Error>) -> Void) {
        let url = "\(baseURL)/users/\(userId)/cars"
        let parameters: [String: Any] = ["plate": plate]
        
        AF.request(url, method: .post, parameters: parameters, encoding: JSONEncoding.default)
            .validate()
            .response { response in
                switch response.response?.statusCode {
                case 201:
                    completion(.success("Car added successfully"))
                case 400:
                    completion(.failure(NSError(domain: "", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid car plate format"])))
                case 500:
                    completion(.failure(NSError(domain: "", code: 500, userInfo: [NSLocalizedDescriptionKey: "Internal server error"])))
                default:
                    completion(.failure(NSError(domain: "", code: response.response?.statusCode ?? 0, userInfo: [NSLocalizedDescriptionKey: "Unexpected error"])))
                }
            }
    }
    
    func removeCar(userId: String, plate: String, completion: @escaping (Result<String, Error>) -> Void) {
        let url = "\(baseURL)/users/\(userId)/cars/\(plate)"
        
        AF.request(url, method: .delete)
            .validate()
            .response { response in
                switch response.response?.statusCode {
                case 200:
                    completion(.success("Car removed successfully"))
                case 404:
                    completion(.failure(NSError(domain: "", code: 404, userInfo: [NSLocalizedDescriptionKey: "Car not found or user not associated with the car"])))
                case 500:
                    completion(.failure(NSError(domain: "", code: 500, userInfo: [NSLocalizedDescriptionKey: "Internal server error"])))
                default:
                    completion(.failure(NSError(domain: "", code: response.response?.statusCode ?? 0, userInfo: [NSLocalizedDescriptionKey: "Unexpected error"])))
                }
            }
    }
    
    func blockCar(userId: String, plate: String, blockedPlate: String, completion: @escaping (Result<String, Error>) -> Void) {
        let url = "\(baseURL)/users/\(userId)/cars/\(plate)/blocking/\(blockedPlate)"
        
        AF.request(url, method: .put)
            .validate()
            .response { response in
                switch response.response?.statusCode {
                case 200:
                    completion(.success("Car blocked successfully"))
                case 404:
                    completion(.failure(NSError(domain: "", code: 404, userInfo: [NSLocalizedDescriptionKey: "Car or blocked car not found"])))
                case 500:
                    completion(.failure(NSError(domain: "", code: 500, userInfo: [NSLocalizedDescriptionKey: "Internal server error"])))
                default:
                    completion(.failure(NSError(domain: "", code: response.response?.statusCode ?? 0, userInfo: [NSLocalizedDescriptionKey: "Unexpected error"])))
                }
            }
    }
    
    func getCurrentCar(userId: String, completion: @escaping (Result<Car, Error>) -> Void) {
        let url = "\(baseURL)/users/\(userId)/currentCar"
        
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
    
    func setCurrentCar(userId: String, plate: String, completion: @escaping (Result<String, Error>) -> Void) {
        let url = "\(baseURL)/users/\(userId)/currentCar"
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
    
    func updateCarStatus(userId: String, plate: String, status: CarStatus, completion: @escaping (Result<String, Error>) -> Void) {
        let url = "\(baseURL)/users/\(userId)/cars/\(plate)/status"
        let parameters: [String: Any] = ["status": status]

        AF.request(url, method: .put, parameters: parameters, encoding: JSONEncoding.default)
            .validate()
            .response { response in
                switch response.response?.statusCode {
                case 200:
                    completion(.success("Car status updated successfully"))
                case 400:
                    completion(.failure(NSError(domain: "", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid status value"])))
                case 404:
                    completion(.failure(NSError(domain: "", code: 404, userInfo: [NSLocalizedDescriptionKey: "Car not found for the user"])))
                case 500:
                    completion(.failure(NSError(domain: "", code: 500, userInfo: [NSLocalizedDescriptionKey: "Internal server error"])))
                default:
                    completion(.failure(NSError(domain: "", code: response.response?.statusCode ?? 0, userInfo: [NSLocalizedDescriptionKey: "Unexpected error"])))
                }
            }
    }

    
    func setAskedRelease(userId: String, plate: String, askedRelease: Bool, completion: @escaping (Result<String, Error>) -> Void) {
        let url = "\(baseURL)/users/\(userId)/cars/\(plate)/askedRelease"
        let parameters: [String: Any] = ["askedRelease": askedRelease]
        
        AF.request(url, method: .put, parameters: parameters, encoding: JSONEncoding.default)
            .validate()
            .response { response in
                switch response.response?.statusCode {
                case 200:
                    completion(.success("AskedRelease flag updated successfully"))
                case 404:
                    completion(.failure(NSError(domain: "", code: 404, userInfo: [NSLocalizedDescriptionKey: "Car not found for the user"])))
                case 500:
                    completion(.failure(NSError(domain: "", code: 500, userInfo: [NSLocalizedDescriptionKey: "Internal server error"])))
                default:
                    completion(.failure(NSError(domain: "", code: response.response?.statusCode ?? 0, userInfo: [NSLocalizedDescriptionKey: "Unexpected error"])))
                }
            }
    }
    
    func setReleaseTime(userId: String, plate: String, releaseTime: String, completion: @escaping (Result<String, Error>) -> Void) {
        let url = "\(baseURL)/users/\(userId)/cars/\(plate)/releaseTime"
        let parameters: [String: Any] = ["releaseTime": releaseTime]
        
        AF.request(url, method: .put, parameters: parameters, encoding: JSONEncoding.default)
            .validate()
            .response { response in
                switch response.response?.statusCode {
                case 200:
                    completion(.success("Release time updated successfully"))
                case 404:
                    completion(.failure(NSError(domain: "", code: 404, userInfo: [NSLocalizedDescriptionKey: "Car not found for the user"])))
                case 500:
                    completion(.failure(NSError(domain: "", code: 500, userInfo: [NSLocalizedDescriptionKey: "Internal server error"])))
                default:
                    completion(.failure(NSError(domain: "", code: response.response?.statusCode ?? 0, userInfo: [NSLocalizedDescriptionKey: "Unexpected error"])))
                }
            }
    }
}
