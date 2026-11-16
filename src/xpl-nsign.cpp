#include <Rcpp.h>
using namespace Rcpp;

//' Return sign
//'
//' @param x A numeric vector
//' @export
// [[Rcpp::export]]
double xpl_nsignC(NumericVector x) {
    
    int n = x.size();
    int count = 1;

    if (n == 0) {
        return 0;
    }

    for(int i = 1; i < n; i++) {
        int l = i - 1;
        if(x[i] != x[l]) {
            count++;
        }
    }
    
    return count;
}




