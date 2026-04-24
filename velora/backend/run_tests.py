#!/usr/bin/env python3
"""
VELORA Backend Test Runner
Comprehensive test execution script with multiple run modes
Updated to include Voice Search feature tests
"""

import sys
import os
import subprocess
import argparse
from pathlib import Path


class Colors:
    """ANSI color codes for terminal output"""
    HEADER = '\033[95m'
    BLUE = '\033[94m'
    CYAN = '\033[96m'
    GREEN = '\033[92m'
    YELLOW = '\033[93m'
    RED = '\033[91m'
    END = '\033[0m'
    BOLD = '\033[1m'


def print_header(text):
    """Print formatted header"""
    print(f"\n{Colors.BOLD}{Colors.CYAN}{'='*70}{Colors.END}")
    print(f"{Colors.BOLD}{Colors.CYAN}{text.center(70)}{Colors.END}")
    print(f"{Colors.BOLD}{Colors.CYAN}{'='*70}{Colors.END}\n")


def run_command(cmd, description):
    """Run a shell command and report results"""
    print(f"{Colors.BLUE}▶ {description}...{Colors.END}")
    try:
        result = subprocess.run(cmd, shell=True, check=True, capture_output=False)
        print(f"{Colors.GREEN}✓ {description} completed successfully{Colors.END}\n")
        return True
    except subprocess.CalledProcessError as e:
        print(f"{Colors.RED}✗ {description} failed{Colors.END}\n")
        return False


def run_all_tests():
    """Run all tests"""
    print_header("Running All Tests")
    return run_command("pytest tests/", "All tests")


def run_unit_tests():
    """Run only unit tests"""
    print_header("Running Unit Tests")
    return run_command("pytest tests/unit/ -m unit -v", "Unit tests")


def run_integration_tests():
    """Run only integration tests"""
    print_header("Running Integration Tests")
    return run_command("pytest tests/integration/ -m integration -v", "Integration tests")


def run_e2e_tests():
    """Run only end-to-end tests"""
    print_header("Running End-to-End Tests")
    return run_command("pytest tests/e2e/ -m e2e -v", "End-to-end tests")


def run_auth_tests():
    """Run authentication-related tests"""
    print_header("Running Authentication Tests")
    return run_command("pytest -m auth -v", "Authentication tests")


def run_stt_tests():
    """Run speech-to-text tests"""
    print_header("Running Speech-to-Text Tests")
    return run_command("pytest -m stt -v", "Speech-to-text tests")


def run_voice_search_tests():
    """Run voice search tests (NEW)"""
    print_header("Running Voice Search Tests")
    return run_command("pytest -m voice_search -v", "Voice search tests")


def run_tts_tests():
    """Run text-to-speech tests (NEW)"""
    print_header("Running Text-to-Speech Tests")
    return run_command("pytest -m tts -v", "Text-to-speech tests")


def run_nlp_tests():
    """Run NLP-related tests (NEW)"""
    print_header("Running NLP Tests")
    return run_command("pytest -m nlp -v", "NLP tests")


def run_voice_search_unit_tests():
    """Run voice search unit tests only (NEW)"""
    print_header("Running Voice Search Unit Tests")
    return run_command(
        "pytest tests/unit/test_voice_search.py -v",
        "Voice search unit tests"
    )


def run_voice_search_integration_tests():
    """Run voice search integration tests only (NEW)"""
    print_header("Running Voice Search Integration Tests")
    return run_command(
        "pytest tests/integration/test_voice_search_routes.py -v",
        "Voice search integration tests"
    )


def run_voice_search_e2e_tests():
    """Run voice search E2E tests only (NEW)"""
    print_header("Running Voice Search E2E Tests")
    return run_command(
        "pytest tests/e2e/test_voice_search_flows.py -v",
        "Voice search E2E tests"
    )


def run_voice_search_all():
    """Run all voice search tests (NEW)"""
    print_header("Running All Voice Search Tests")
    return run_command(
        "pytest tests/unit/test_voice_search.py "
        "tests/integration/test_voice_search_routes.py "
        "tests/e2e/test_voice_search_flows.py -v",
        "All voice search tests"
    )


def run_smoke_tests():
    """Run smoke tests"""
    print_header("Running Smoke Tests")
    return run_command("pytest -m smoke -v", "Smoke tests")


def run_with_coverage():
    """Run tests with coverage report"""
    print_header("Running Tests with Coverage")
    success = run_command(
        "pytest --cov=app --cov=speech_to_text --cov=voice_search "
        "--cov-report=html --cov-report=term",
        "Tests with coverage"
    )
    if success:
        print(f"{Colors.GREEN}Coverage report generated in htmlcov/index.html{Colors.END}\n")
    return success


def run_voice_search_coverage():
    """Run voice search tests with coverage (NEW)"""
    print_header("Running Voice Search Tests with Coverage")
    success = run_command(
        "pytest tests/unit/test_voice_search.py "
        "tests/integration/test_voice_search_routes.py "
        "tests/e2e/test_voice_search_flows.py "
        "--cov=voice_search --cov-report=html --cov-report=term",
        "Voice search tests with coverage"
    )
    if success:
        print(f"{Colors.GREEN}Voice search coverage report: htmlcov/index.html{Colors.END}\n")
    return success


def run_specific_file(filepath):
    """Run tests in a specific file"""
    print_header(f"Running Tests in {filepath}")
    return run_command(f"pytest {filepath} -v", f"Tests in {filepath}")


def run_quick_tests():
    """Run quick tests (exclude slow tests)"""
    print_header("Running Quick Tests")
    return run_command("pytest -m 'not slow' -v", "Quick tests")


def run_failed_tests():
    """Re-run only failed tests from last run"""
    print_header("Re-running Failed Tests")
    return run_command("pytest --lf -v", "Failed tests")


def run_verbose():
    """Run tests with verbose output"""
    print_header("Running Tests (Verbose)")
    return run_command("pytest -vv", "Verbose tests")


def run_parallel():
    """Run tests in parallel"""
    print_header("Running Tests in Parallel")
    print(f"{Colors.YELLOW}Note: Install pytest-xdist for parallel execution{Colors.END}")
    return run_command("pytest -n auto", "Parallel tests")


def generate_coverage_badge():
    """Generate coverage badge"""
    print_header("Generating Coverage Badge")
    return run_command("coverage-badge -o coverage.svg -f", "Coverage badge generation")


def main():
    """Main entry point"""
    parser = argparse.ArgumentParser(
        description="VELORA Backend Test Runner - Updated with Voice Search Tests",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Examples:
  python run_tests.py                           # Run all tests
  python run_tests.py --unit                    # Run only unit tests
  python run_tests.py --integration             # Run only integration tests
  python run_tests.py --coverage                # Run with coverage report
  python run_tests.py --voice-search            # Run all voice search tests (NEW)
  python run_tests.py --voice-search-unit       # Run voice search unit tests (NEW)
  python run_tests.py --voice-search-coverage   # Run voice search with coverage (NEW)
  python run_tests.py --file tests/unit/test_voice_search.py  # Run specific file
        """
    )
    
    # Existing options
    parser.add_argument('--all', action='store_true', help='Run all tests (default)')
    parser.add_argument('--unit', action='store_true', help='Run unit tests only')
    parser.add_argument('--integration', action='store_true', help='Run integration tests only')
    parser.add_argument('--e2e', action='store_true', help='Run end-to-end tests only')
    parser.add_argument('--auth', action='store_true', help='Run authentication tests')
    parser.add_argument('--stt', action='store_true', help='Run speech-to-text tests')
    parser.add_argument('--smoke', action='store_true', help='Run smoke tests')
    parser.add_argument('--coverage', action='store_true', help='Run with coverage report')
    parser.add_argument('--file', type=str, help='Run tests in specific file')
    parser.add_argument('--quick', action='store_true', help='Run quick tests (exclude slow)')
    parser.add_argument('--failed', action='store_true', help='Re-run only failed tests')
    parser.add_argument('--verbose', action='store_true', help='Run with verbose output')
    parser.add_argument('--parallel', action='store_true', help='Run tests in parallel')
    parser.add_argument('--badge', action='store_true', help='Generate coverage badge')
    
    # NEW: Voice Search options
    parser.add_argument('--voice-search', action='store_true', 
                       help='Run all voice search tests (NEW)')
    parser.add_argument('--voice-search-unit', action='store_true',
                       help='Run voice search unit tests only (NEW)')
    parser.add_argument('--voice-search-integration', action='store_true',
                       help='Run voice search integration tests only (NEW)')
    parser.add_argument('--voice-search-e2e', action='store_true',
                       help='Run voice search E2E tests only (NEW)')
    parser.add_argument('--voice-search-coverage', action='store_true',
                       help='Run voice search tests with coverage (NEW)')
    parser.add_argument('--tts', action='store_true', help='Run text-to-speech tests (NEW)')
    parser.add_argument('--nlp', action='store_true', help='Run NLP tests (NEW)')
    
    args = parser.parse_args()
    
    # Print welcome message
    print(f"\n{Colors.BOLD}{Colors.HEADER}")
    print("╔════════════════════════════════════════════════════════════════════╗")
    print("║                  VELORA Backend Test Suite                        ║")
    print("║              Updated with Voice Search Tests                      ║")
    print("╚════════════════════════════════════════════════════════════════════╝")
    print(f"{Colors.END}")
    
    # Determine which tests to run
    success = True
    
    # Voice Search tests (NEW)
    if args.voice_search:
        success = run_voice_search_all()
    elif args.voice_search_unit:
        success = run_voice_search_unit_tests()
    elif args.voice_search_integration:
        success = run_voice_search_integration_tests()
    elif args.voice_search_e2e:
        success = run_voice_search_e2e_tests()
    elif args.voice_search_coverage:
        success = run_voice_search_coverage()
    elif args.tts:
        success = run_tts_tests()
    elif args.nlp:
        success = run_nlp_tests()
    # Existing tests
    elif args.unit:
        success = run_unit_tests()
    elif args.integration:
        success = run_integration_tests()
    elif args.e2e:
        success = run_e2e_tests()
    elif args.auth:
        success = run_auth_tests()
    elif args.stt:
        success = run_stt_tests()
    elif args.smoke:
        success = run_smoke_tests()
    elif args.coverage:
        success = run_with_coverage()
    elif args.file:
        success = run_specific_file(args.file)
    elif args.quick:
        success = run_quick_tests()
    elif args.failed:
        success = run_failed_tests()
    elif args.verbose:
        success = run_verbose()
    elif args.parallel:
        success = run_parallel()
    elif args.badge:
        success = generate_coverage_badge()
    else:
        # Default: run all tests
        success = run_all_tests()
    
    # Print summary
    print_header("Test Execution Summary")
    if success:
        print(f"{Colors.GREEN}{Colors.BOLD}✓ Tests completed successfully!{Colors.END}\n")
        sys.exit(0)
    else:
        print(f"{Colors.RED}{Colors.BOLD}✗ Some tests failed!{Colors.END}\n")
        sys.exit(1)


if __name__ == "__main__":
    main()