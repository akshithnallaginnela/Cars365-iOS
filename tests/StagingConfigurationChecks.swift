import Foundation

@main
enum StagingConfigurationChecks {
    static func main() {
        precondition(APIConfiguration.isTesting, "The phone test package must not use the production environment.")
        precondition(APIConfiguration.baseURL.host == "markandeya-car-bazar-api-staging.adminmarkandeyacarbazar.workers.dev",
            "The phone test package must use the isolated staging API.")
        print("Staging configuration passed: isolated API and test payments.")
    }
}
