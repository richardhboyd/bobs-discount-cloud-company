def validate_user(api_key: str) -> str:
    if api_key == "SOME_API_KEY":
        return "bob_test_user"
    else:
        raise Exception("USER NOT FOUND")