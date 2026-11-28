#include <Rcpp.h>
using namespace Rcpp;

//' Repeat data
//'
//' @param ln A numeric vector of group sizes
//' @param ly A numeric vector with one element per group
//' @export
// [[Rcpp::export]]
List xpl_gvar(NumericVector ln, NumericVector ly) {
  
    if (ln.size() != ly.size()) {
        stop("'ln' and 'ly' must have the same length");
    }

    int n = static_cast<int>(ly.size());
    List out(n);
    
    for(int i = 0; i < n; i++) {
        out[i] = rep(i, ln[i]);
    }

    return out;
    
}
