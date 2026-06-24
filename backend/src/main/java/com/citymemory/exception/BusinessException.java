package com.citymemory.exception;

import org.springframework.http.HttpStatus;

public class BusinessException extends RuntimeException {
    
    private final HttpStatus status;
    private final int code;
    
    public BusinessException(String message) {
        super(message);
        this.status = HttpStatus.BAD_REQUEST;
        this.code = 400;
    }
    
    public BusinessException(String message, HttpStatus status) {
        super(message);
        this.status = status;
        this.code = status.value();
    }
    
    public BusinessException(String message, HttpStatus status, int code) {
        super(message);
        this.status = status;
        this.code = code;
    }
    
    public HttpStatus getStatus() {
        return status;
    }
    
    public int getCode() {
        return code;
    }
}
